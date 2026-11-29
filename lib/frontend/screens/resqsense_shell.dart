import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models/rescue_state.dart' as backend;
import '../../data/repositories/rescue_repository.dart';
import '../contracts/backend_presentation.dart';
import '../contracts/presentation_state.dart';
import '../theme/stitch_theme.dart';
import '../widgets/stitch_instruments.dart';
import 'app_info_screen.dart';
import 'dashboard_screen.dart';
import 'detection_assessment_screen.dart';
import 'device_management_screen.dart';
import 'event_history_screen.dart';
import 'live_monitoring_screen.dart';

class ResQsenseShell extends StatefulWidget {
  const ResQsenseShell({
    super.key,
    required this.repository,
    required this.themeMode,
  });

  final RescueRepository repository;
  final ValueNotifier<ThemeMode> themeMode;

  @override
  State<ResQsenseShell> createState() => _ResQsenseShellState();
}

class _ResQsenseShellState extends State<ResQsenseShell> {
  static const _pageSize = 50;
  int _selectedIndex = 0;
  final _pages = PageStorageBucket();
  late final ValueNotifier<backend.RescueState> _telemetryView;
  EventFilter _historyFilter = EventFilter.all;
  late StreamSubscription<backend.RescueState> _stateSub;
  late bool _databaseReady;
  List<HistoryEntry> _history = [];
  int _detectionOffset = 0;
  int _assessmentOffset = 0;
  bool _isBusy = false;
  bool _isAcknowledging = false;
  bool _isHistoryLoading = false;
  String? _historyError;

  @override
  void initState() {
    super.initState();
    final repo = widget.repository;
    _telemetryView = ValueNotifier(repo.current);
    _databaseReady = repo.current.databaseReady;
    _stateSub = repo.state.listen((next) {
      if (!mounted) return;
      final databaseChanged = next.databaseReady != _databaseReady;
      if (databaseChanged) setState(() => _databaseReady = next.databaseReady);
      final previous = _telemetryView.value;
      if (_selectedIndex != 4 ||
          previous.alarmStatus != next.alarmStatus ||
          previous.latestDetection?.id != next.latestDetection?.id ||
          previous.connection != next.connection ||
          previous.nextRetryDelay != next.nextRetryDelay ||
          previous.errorMessage != next.errorMessage ||
          previous.audioError != next.audioError ||
          previous.vibrationError != next.vibrationError ||
          previous.storageError != next.storageError) {
        _telemetryView.value = next;
      }
      if (databaseChanged && _databaseReady && _selectedIndex == 4) {
        unawaited(_loadHistory());
      }
    });
  }

  @override
  void dispose() {
    _telemetryView.dispose();
    unawaited(_stateSub.cancel());
    super.dispose();
  }

  Future<void> _loadHistory({bool older = false}) async {
    final repo = widget.repository;
    final state = repo.current;
    if (_isHistoryLoading || !state.databaseReady) return;
    setState(() {
      _isHistoryLoading = true;
      _historyError = null;
    });
    final detectionEnd = older
        ? _detectionOffset
        : state.persistedDetectionCount;
    final assessmentEnd = older
        ? _assessmentOffset
        : state.persistedAssessmentCount;
    final detectionStart = math.max(0, detectionEnd - _pageSize);
    final assessmentStart = math.max(0, assessmentEnd - _pageSize);
    try {
      final (detections, assessments) = await (
        repo.loadDetectionHistory(
          limit: detectionEnd - detectionStart,
          offset: detectionStart,
        ),
        repo.loadAssessmentHistory(
          limit: assessmentEnd - assessmentStart,
          offset: assessmentStart,
        ),
      ).wait;
      if (!mounted) return;
      final byId = {
        if (older)
          for (final entry in _history) entry.id: entry,
        for (final event in detections)
          'radar:${event.id}': presentDetection(event),
        for (final record in assessments)
          'optical:${record.id}': presentAssessment(record),
      };
      final entries = byId.values.toList()
        ..sort((a, b) {
          final time = b.timestamp.compareTo(a.timestamp);
          return time == 0 ? b.id.compareTo(a.id) : time;
        });
      setState(() {
        _history = entries;
        _detectionOffset = detectionStart;
        _assessmentOffset = assessmentStart;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _historyError = 'Unable to load saved history.');
      }
    } finally {
      if (mounted) setState(() => _isHistoryLoading = false);
    }
  }

  Future<void> _action(
    Future<void> Function() action,
    String error, {
    bool ack = false,
  }) async {
    if (ack ? _isAcknowledging : _isBusy) return;
    setState(() {
      if (ack) {
        _isAcknowledging = true;
      } else {
        _isBusy = true;
      }
    });
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error)));
      }
    } finally {
      if (mounted) {
        setState(() {
          if (ack) {
            _isAcknowledging = false;
          } else {
            _isBusy = false;
          }
        });
      }
    }
  }

  void _openAppInfo() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StreamBuilder<backend.RescueState>(
          stream: widget.repository.state,
          initialData: widget.repository.current,
          builder: (_, snapshot) => ValueListenableBuilder<ThemeMode>(
            valueListenable: widget.themeMode,
            builder: (_, mode, _) => AppInfoScreen(
              state: presentRescueState(
                snapshot.data ?? widget.repository.current,
              ),
              themeMode: mode,
              onThemeModeChanged: (next) => widget.themeMode.value = next,
            ),
          ),
        ),
      ),
    );
  }

  void _selectDestination(int index) {
    if (index != _selectedIndex) {
      setState(() => _selectedIndex = index);
      _telemetryView.value = widget.repository.current;
    }
    if (index == 4) unawaited(_loadHistory());
  }

  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: StitchSpace.width),
            child: Column(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.surface,
                    border: Border(bottom: BorderSide(color: c.line)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: StitchSpace.page,
                      vertical: StitchSpace.md,
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.radar, color: c.primary, size: 18),
                        const SizedBox(width: StitchSpace.sm),
                        const Expanded(
                          child: Text('ResQsense', style: StitchType.title),
                        ),
                        IconButton(
                          tooltip: 'App Info & Diagnostics',
                          onPressed: _openAppInfo,
                          constraints: const BoxConstraints(
                            minWidth: StitchSpace.touch,
                            minHeight: StitchSpace.touch,
                          ),
                          icon: Icon(Icons.tune, color: c.muted, size: 22),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: PageStorage(
                    bucket: _pages,
                    child: ValueListenableBuilder<backend.RescueState>(
                      valueListenable: _telemetryView,
                      builder: (context, snapshot, _) => _destination(snapshot),
                    ),
                  ),
                ),
                _StitchNavigation(
                  index: _selectedIndex,
                  onSelected: _selectDestination,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _destination(backend.RescueState snapshot) {
    final repo = widget.repository;
    final state = presentRescueState(snapshot);
    void connect() => unawaited(
      _action(
        () => repo.connect(repo.current.endpoint),
        'Could not connect to the probe.',
      ),
    );
    void disconnect() =>
        unawaited(_action(repo.disconnect, 'Could not disconnect.'));
    void acknowledge() => unawaited(
      _action(
        repo.acknowledgeAlarm,
        'Could not acknowledge the alarm.',
        ack: true,
      ),
    );

    final includeStorage = _selectedIndex != 4;
    final notice =
        state.alarmState == AlarmStatus.active ||
            state.connectionState == ConnectionStatus.reconnecting ||
            state.errors.keys.any((key) => includeStorage || key != 'Storage')
        ? ProbeNotice(
            state: state,
            onAcknowledge: acknowledge,
            isAcknowledging: _isAcknowledging,
            includeStorage: includeStorage,
          )
        : null;

    return switch (_selectedIndex) {
      0 => DashboardScreen(
        state: state,
        isBusy: _isBusy,
        notice: notice,
        onConnect: state.canConnect ? connect : null,
        onDisconnect: state.canDisconnect ? disconnect : null,
      ),
      1 => LiveMonitoringScreen(state: state, notice: notice),
      2 => DetectionAssessmentScreen(
        state: state,
        notice: notice,
        previousReadings: snapshot.recentAssessments.reversed
            .where((record) => record.id != snapshot.activeAssessment?.id)
            .take(2)
            .map(presentAssessment)
            .toList(),
      ),
      3 => DeviceManagementScreen(
        state: state,
        isBusy: _isBusy,
        notice: notice,
        onConnect: state.canConnect ? connect : null,
        onDisconnect: state.canDisconnect ? disconnect : null,
      ),
      _ => EventHistoryScreen(
        events: _history,
        isLoading:
            _isHistoryLoading ||
            (!_databaseReady && state.errors['Storage'] == null),
        filter: _historyFilter,
        onFilter: (filter) => setState(() => _historyFilter = filter),
        onOverview: () => _selectDestination(0),
        notice: notice,
        errorMessage: _historyError ?? state.errors['Storage'],
        onRefresh: _databaseReady ? _loadHistory : null,
        onLoadOlder:
            _databaseReady && (_detectionOffset > 0 || _assessmentOffset > 0)
            ? () => _loadHistory(older: true)
            : null,
      ),
    };
  }
}

class _StitchNavigation extends StatelessWidget {
  const _StitchNavigation({required this.index, required this.onSelected});
  final int index;
  final ValueChanged<int> onSelected;

  static const _destinations = [
    ('Overview', Icons.dashboard_outlined, Icons.dashboard),
    ('Live', Icons.sensors, Icons.sensors),
    ('Assess', Icons.favorite_border, Icons.favorite),
    ('Devices', Icons.router_outlined, Icons.router),
    ('History', Icons.history, Icons.history),
  ];

  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.low,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(StitchSpace.sm),
        child: Row(
          children: [
            for (final (i, (label, outline, filled))
                in _destinations.indexed) ...[
              if (i != 0) const SizedBox(width: StitchSpace.xs),
              Expanded(
                child: Semantics(
                  selected: i == index,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(
                        StitchSpace.touch,
                        StitchSpace.touch,
                      ),
                      padding: const EdgeInsets.all(StitchSpace.xs),
                      foregroundColor: i == index ? c.onSelection : c.muted,
                      backgroundColor: i == index
                          ? c.selection
                          : Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(StitchSpace.radius),
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: StitchType.labelSm,
                      animationDuration: instrumentMotion(context),
                    ),
                    onPressed: () => onSelected(i),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(i == index ? filled : outline, size: 18),
                        const SizedBox(height: StitchSpace.xs),
                        Text(label, textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
