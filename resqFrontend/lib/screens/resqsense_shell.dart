import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../contracts/rescue_repository.dart';
import '../widgets/alarm_and_warning_banners.dart';
import '../widgets/persistent_status_bar.dart';
import 'app_info_screen.dart';
import 'dashboard_screen.dart';
import 'detection_assessment_screen.dart';
import 'device_management_screen.dart';
import 'event_history_screen.dart';
import 'live_monitoring_screen.dart';

class ResQsenseShell extends StatefulWidget {
  const ResQsenseShell({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
    this.repository,
    this.stateOverride,
    this.historyOverride,
    this.discoveredDevicesOverride,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  /// Real CP-07 backend repository. Null when running prior to CP-07.
  final RescueRepository? repository;

  /// Optional immutable state injection for deterministic widget testing
  /// without creating fake/mock repositories.
  final RescueState? stateOverride;
  final List<DetectionEvent>? historyOverride;
  final List<RescueDevice>? discoveredDevicesOverride;

  @override
  State<ResQsenseShell> createState() => _ResQsenseShellState();
}

class _ResQsenseShellState extends State<ResQsenseShell> {
  int _selectedIndex = 0;
  RescueState _state = RescueState.initial();
  List<RescueDevice> _discoveredDevices = const <RescueDevice>[];
  List<DetectionEvent> _history = const <DetectionEvent>[];

  bool _isScanning = false;
  bool _isBusy = false;
  bool _isAcknowledging = false;
  bool _isHistoryLoading = false;
  String? _historyError;
  DateTime _now = DateTime.now();

  StreamSubscription<RescueState>? _stateSub;
  StreamSubscription<List<RescueDevice>>? _scanSub;
  Timer? _clockTimer;

  bool get _isIntegrated => widget.repository != null;

  RescueState get _effectiveState => widget.stateOverride ?? _state;

  List<RescueDevice> get _effectiveDevices =>
      widget.discoveredDevicesOverride ?? _discoveredDevices;

  List<DetectionEvent> get _effectiveHistory =>
      widget.historyOverride ?? _history;

  @override
  void initState() {
    super.initState();
    _bindRepository(widget.repository);
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void didUpdateWidget(covariant ResQsenseShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      _unbindRepository();
      _bindRepository(widget.repository);
    }
  }

  void _bindRepository(RescueRepository? repo) {
    if (repo == null) return;
    _stateSub = repo.state.listen(
      (RescueState nextState) {
        final bool alarmJustActivated =
            _state.alarmState != AlarmStatus.active &&
            nextState.alarmState == AlarmStatus.active;
        if (alarmJustActivated) {
          HapticFeedback.heavyImpact();
        }
        if (mounted) {
          setState(() {
            _state = nextState;
            _now = DateTime.now();
          });
        }
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          _state = RescueState(
            connectionState: _state.connectionState,
            connectedDevice: _state.connectedDevice,
            monitoringActive: _state.monitoringActive,
            radarReading: _state.radarReading,
            radarHealth: _state.radarHealth,
            opticalContactState: _state.opticalContactState,
            opticalHealth: _state.opticalHealth,
            vitalReading: _state.vitalReading,
            measurementStatus: _state.measurementStatus,
            currentAssessmentState: _state.currentAssessmentState,
            alarmState: _state.alarmState,
            alarmTimestamp: _state.alarmTimestamp,
            retainedDetectionTimestamp: _state.retainedDetectionTimestamp,
            lastValidPacketTime: _state.lastValidPacketTime,
            radarStreamFreshness: _state.radarStreamFreshness,
            opticalStreamFreshness: _state.opticalStreamFreshness,
            recoverableError: RecoverableError(
              code: 'STATE_STREAM',
              message: error.toString(),
              timestamp: DateTime.now(),
            ),
          );
        });
      },
    );
    _loadHistory();
  }

  void _unbindRepository() {
    _stateSub?.cancel();
    _stateSub = null;
    _scanSub?.cancel();
    _scanSub = null;
    _isScanning = false;
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _unbindRepository();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final RescueRepository? repo = widget.repository;
    if (repo == null) return;
    setState(() {
      _isHistoryLoading = true;
      _historyError = null;
    });
    try {
      final List<DetectionEvent> loaded = await repo.getHistory();
      if (!mounted) return;
      setState(() {
        _history = loaded;
        _isHistoryLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _historyError = e.toString();
        _isHistoryLoading = false;
      });
    }
  }

  void _startScan() {
    final RescueRepository? repo = widget.repository;
    if (repo == null) return;
    _scanSub?.cancel();
    setState(() {
      _isScanning = true;
      _discoveredDevices = const <RescueDevice>[];
    });
    _scanSub = repo.scanDevices().listen(
      (List<RescueDevice> devices) {
        if (!mounted) return;
        setState(() => _discoveredDevices = devices);
      },
      onDone: () {
        if (!mounted) return;
        setState(() => _isScanning = false);
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() => _isScanning = false);
        _showActionError('BLE scan failed: $error');
      },
    );
  }

  void _stopScan() {
    _scanSub?.cancel();
    _scanSub = null;
    if (mounted) {
      setState(() => _isScanning = false);
    }
  }

  Future<void> _runRepositoryAction(
    Future<void> Function(RescueRepository repo) action, {
    required String errorPrefix,
    bool isAck = false,
  }) async {
    final RescueRepository? repo = widget.repository;
    if (repo == null) return;
    setState(() {
      if (isAck) {
        _isAcknowledging = true;
      } else {
        _isBusy = true;
      }
    });
    try {
      await action(repo);
    } catch (e) {
      _showActionError('$errorPrefix: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
          _isAcknowledging = false;
        });
      }
    }
  }

  void _showActionError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _openAppInfo() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AppInfoScreen(
          state: _effectiveState,
          isBackendIntegrated: _isIntegrated,
          themeMode: widget.themeMode,
          onThemeModeChanged: widget.onThemeModeChanged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final RescueState currentState = _effectiveState;
    final VoidCallback? ackCallback = _isIntegrated
        ? () => _runRepositoryAction(
              (RescueRepository r) => r.acknowledgeAlarm(),
              errorPrefix: 'Alarm acknowledgement failed',
              isAck: true,
            )
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ResQsense'),
        actions: <Widget>[
          IconButton(
            tooltip: 'App Info & Diagnostics',
            icon: const Icon(Icons.tune_rounded),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: _openAppInfo,
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          PersistentStatusBar(state: currentState),
          AlarmAndWarningBanners(
            state: currentState,
            isBackendIntegrated: _isIntegrated,
            onAcknowledgeAlarm: ackCallback,
            isAcknowledging: _isAcknowledging,
          ),
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: <Widget>[
                DashboardScreen(
                  state: currentState,
                  now: _now,
                  isBusy: _isBusy,
                  onStartMonitoring: _isIntegrated && currentState.isConnected
                      ? () => _runRepositoryAction(
                            (RescueRepository r) => r.startMonitoring(),
                            errorPrefix: 'Start monitoring failed',
                          )
                      : null,
                  onStopMonitoring: _isIntegrated && currentState.monitoringActive
                      ? () => _runRepositoryAction(
                            (RescueRepository r) => r.stopMonitoring(),
                            errorPrefix: 'Stop monitoring failed',
                          )
                      : null,
                ),
                LiveMonitoringScreen(
                  state: currentState,
                  now: _now,
                ),
                DetectionAssessmentScreen(
                  state: currentState,
                  onAcknowledgeAlarm: ackCallback,
                  isAcknowledging: _isAcknowledging,
                ),
                DeviceManagementScreen(
                  state: currentState,
                  discoveredDevices: _effectiveDevices,
                  isScanning: _isScanning,
                  isBackendIntegrated: _isIntegrated,
                  isBusy: _isBusy,
                  onStartScan: _isIntegrated ? _startScan : null,
                  onStopScan: _isIntegrated ? _stopScan : null,
                  onConnect: _isIntegrated
                      ? (String id) => _runRepositoryAction(
                            (RescueRepository r) => r.connect(id),
                            errorPrefix: 'Connection failed',
                          )
                      : null,
                  onDisconnect: _isIntegrated
                      ? () => _runRepositoryAction(
                            (RescueRepository r) => r.disconnect(),
                            errorPrefix: 'Disconnect failed',
                          )
                      : null,
                ),
                EventHistoryScreen(
                  events: _effectiveHistory,
                  isLoading: _isHistoryLoading,
                  isBackendIntegrated: _isIntegrated,
                  errorMessage: _historyError,
                  onRefresh: _isIntegrated ? _loadHistory : null,
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (int index) {
          setState(() => _selectedIndex = index);
          if (index == 4 && _isIntegrated) {
            _loadHistory();
          }
        },
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.sensors_outlined),
            selectedIcon: Icon(Icons.sensors_rounded),
            label: 'Live',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check_rounded),
            label: 'Assess',
          ),
          NavigationDestination(
            icon: Icon(Icons.bluetooth_outlined),
            selectedIcon: Icon(Icons.bluetooth_rounded),
            label: 'Devices',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'History',
          ),
        ],
      ),
    );
  }
}