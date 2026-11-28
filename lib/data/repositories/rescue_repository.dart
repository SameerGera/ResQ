import 'dart:async';

import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

import '../../core/protocol/packet_decoder.dart';
import '../../domain/detection_engine.dart';
import '../../services/alarm_service.dart';
import '../../services/ble_connection_service.dart';
import '../../services/ble_discovery_service.dart';
import '../../services/monitoring_service.dart';
import '../../services/permission_service.dart';
import '../models/detection_event.dart';
import '../models/rescue_device.dart';
import '../models/rescue_state.dart';

/// Application-level owner of the BLE plugin, discovery, connection, and alerts.
final class RescueRepository {
  RescueRepository({
    FlutterReactiveBle? ble,
    PermissionService? permissions,
    PacketDecoder decoder = const PacketDecoder(),
    DetectionEngine? detectionEngine,
    AlarmService? alarmService,
    MonitoringService? monitoringService,
  }) : _ble = ble ?? FlutterReactiveBle() {
    _permissions = permissions ?? PermissionService();
    discovery = BleDiscoveryService(ble: _ble, permissionService: _permissions);
    _connection = BleConnectionService(
      ble: _ble,
      permissions: _permissions,
      discovery: discovery,
      decoder: decoder,
    );
    _detection = detectionEngine ?? DetectionEngine();
    _alarm = alarmService ?? AlarmService();
    _monitoring = monitoringService ?? MonitoringService();
  }

  static const radarFreshnessMs = 2000;
  static const vitalsFreshnessMs = 3000;
  static const statusFreshnessMs = 3000;

  final FlutterReactiveBle _ble;
  late final PermissionService _permissions;
  late final BleDiscoveryService discovery;
  late final BleConnectionService _connection;
  late final DetectionEngine _detection;
  late final AlarmService _alarm;
  late final MonitoringService _monitoring;

  final _clock = Stopwatch()..start();
  final _controller = StreamController<RescueState>.broadcast();

  StreamSubscription<DiscoverySnapshot>? _discoverySub;
  StreamSubscription<BleLinkUpdate>? _linkSub;
  Timer? _freshnessTimer;
  bool _disposed = false;
  bool _foreground = true;
  int _acceptedGeneration = -1;

  RescueState _state = initialRescueState;
  RescueState get current => _state;
  Stream<RescueState> get state => _controller.stream;

  void start() {
    discovery.start();
    _connection.start();
    _discoverySub = discovery.snapshots.listen((snapshot) {
      _emit(_state.copyWith(discovery: snapshot));
    });
    _linkSub = _connection.updates.listen(_onLink);
    unawaited(discovery.refreshReadiness());
  }

  Future<void> startScan() => discovery.startScan();

  Future<void> stopScan() => discovery.stopScan();

  Future<bool> openSettings() => discovery.openSettings();

  void selectDevice(RescueDevice device) {
    if (_disposed) {
      return;
    }
    _emit(_state.copyWith(selectedDevice: device, clearError: true));
  }

  Future<void> connect([String? deviceId]) {
    final id = deviceId ?? _state.selectedDevice?.id;
    if (id == null || id.isEmpty) {
      _emit(
        _state.copyWith(
          connection: ConnectionPhase.error,
          errorMessage: 'Select a ResQsense device before connecting.',
        ),
      );
      return Future<void>.value();
    }
    if (_state.selectedDevice == null || _state.selectedDevice!.id != id) {
      RescueDevice? match;
      for (final candidate in _state.discovery.candidates) {
        if (candidate.id == id) {
          match = candidate;
          break;
        }
      }
      _emit(
        _state.copyWith(
          selectedDevice:
              match ??
              RescueDevice(
                id: id,
                advertisedName: '',
                rssiDbm: 0,
                advertisesCanonicalService: false,
                lastObserved: DateTime.now(),
              ),
        ),
      );
    }
    return _connection.connect(id);
  }

  Future<void> cancelConnect() => _connection.cancelConnect();

  Future<void> disconnect() => _connection.disconnect();

  Future<void> acknowledgeAlarm() async {
    _detection.acknowledge();
    await _alarm.stop();
    _emit(
      _state.copyWith(
        alarmStatus: _detection.alarmStatus,
        clearAudioError: true,
        clearVibrationError: true,
      ),
    );
  }

  List<DetectionEvent> getHistory() => _detection.events;

  void setForeground(bool foreground) {
    discovery.setForeground(foreground);
    _foreground = foreground;
    if (!foreground) {
      _alarm.setOutputsAllowed(false);
      unawaited(_alarm.stop());
    }
    unawaited(_reconcileMonitoring());
  }

  Future<void> refreshReadiness() => discovery.refreshReadiness();

  Future<void> dispose() async {
    _disposed = true;
    _freshnessTimer?.cancel();
    await _discoverySub?.cancel();
    await _linkSub?.cancel();
    await _alarm.dispose();
    await _monitoring.dispose();
    await _connection.dispose();
    await discovery.dispose();
    await _controller.close();
  }

  void _onLink(BleLinkUpdate update) {
    if (_disposed) {
      return;
    }
    if (update.phase == BleLinkPhase.connecting) {
      _acceptedGeneration = update.generation;
      _stopFreshness();
      _emit(
        _clearedSession(
          connection: ConnectionPhase.connecting,
          clearError: true,
        ),
      );
      unawaited(_reconcileMonitoring());
      return;
    }
    if (update.generation < _acceptedGeneration) {
      return;
    }
    _acceptedGeneration = update.generation;

    if (update.decodeRejected) {
      _emit(_state.copyWith(decodeRejectCount: _state.decodeRejectCount + 1));
    }

    var next = _state.copyWith(
      connection: _mapPhase(update.phase),
      deviceInfo: update.deviceInfo,
      radar: update.radar,
      vitals: update.vitals,
      deviceStatus: update.deviceStatus,
      protocolCompatible: update.phase == BleLinkPhase.ready
          ? true
          : (update.phase == BleLinkPhase.disconnected ||
                    update.phase == BleLinkPhase.error
                ? false
                : _state.protocolCompatible),
      errorMessage: update.errorMessage,
      clearError:
          update.errorMessage == null && update.phase != BleLinkPhase.error,
    );

    final now = _clock.elapsedMilliseconds;
    if (update.radar != null) {
      next = next.copyWith(lastRadarValidAtMs: now, radarFresh: true);
    }
    if (update.vitals != null) {
      next = next.copyWith(lastVitalsValidAtMs: now, vitalsFresh: true);
    }
    if (update.deviceStatus != null) {
      next = next.copyWith(lastStatusValidAtMs: now, statusFresh: true);
    }

    if (update.phase == BleLinkPhase.disconnected ||
        update.phase == BleLinkPhase.error ||
        update.phase == BleLinkPhase.disconnecting) {
      _stopFreshness();
      next = _clearedLive(
        next.copyWith(
          connection: _mapPhase(update.phase),
          protocolCompatible: false,
          errorMessage: update.errorMessage,
        ),
      );
    } else if (update.phase == BleLinkPhase.ready) {
      _startFreshness();
    }

    next = _refreshFreshness(next);
    final monitoring = _foreground && next.connection == ConnectionPhase.ready;
    next = next.copyWith(monitoringActive: monitoring);
    _emit(next);
    unawaited(_reconcileMonitoring());
    _evaluateDetection(next, fromLiveNotification: !update.fromSnapshot);
  }

  Future<void> _reconcileMonitoring() async {
    final want = _foreground && _state.connection == ConnectionPhase.ready;
    _alarm.setOutputsAllowed(want);
    if (_state.monitoringActive != want) {
      _emit(_state.copyWith(monitoringActive: want));
    }
    await _monitoring.setDesired(want);
    if (!want) {
      await _alarm.stop();
    }
  }

  void _evaluateDetection(
    RescueState state, {
    required bool fromLiveNotification,
  }) {
    final result = _detection.evaluate(
      monitoringActive: state.monitoringActive,
      connection: state.connection,
      deviceId: state.selectedDevice?.id,
      bootIdentifier: state.deviceInfo?.bootIdentifier,
      radarFresh: state.radarFresh,
      radar: state.radar,
      fromLiveNotification: fromLiveNotification,
    );
    _emit(
      _state.copyWith(
        alarmStatus: result.alarmStatus,
        latestDetection: result.latestEvent,
        recentDetections: result.events,
      ),
    );
    if (result.shouldStartAlarm) {
      unawaited(_playAlarm());
    }
  }

  Future<void> _playAlarm() async {
    final output = await _alarm.playDetectionAlert();
    if (_disposed) {
      return;
    }
    _emit(
      _state.copyWith(
        audioError: output.audioError,
        vibrationError: output.vibrationError,
        clearAudioError: output.audioError == null,
        clearVibrationError: output.vibrationError == null,
      ),
    );
  }

  RescueState _clearedSession({
    required ConnectionPhase connection,
    bool clearError = false,
  }) {
    return _state.copyWith(
      connection: connection,
      protocolCompatible: false,
      clearDeviceInfo: true,
      clearRadar: true,
      clearVitals: true,
      clearStatus: true,
      radarFresh: false,
      vitalsFresh: false,
      statusFresh: false,
      clearLastRadar: true,
      clearLastVitals: true,
      clearLastStatus: true,
      decodeRejectCount: 0,
      monitoringActive: false,
      clearError: clearError,
    );
  }

  RescueState _clearedLive(RescueState state) {
    return state.copyWith(
      clearRadar: true,
      clearVitals: true,
      clearStatus: true,
      clearDeviceInfo: true,
      radarFresh: false,
      vitalsFresh: false,
      statusFresh: false,
      clearLastRadar: true,
      clearLastVitals: true,
      clearLastStatus: true,
      monitoringActive: false,
    );
  }

  void _startFreshness() {
    _freshnessTimer?.cancel();
    _freshnessTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (_disposed) {
        return;
      }
      _emit(_refreshFreshness(_state));
    });
  }

  void _stopFreshness() {
    _freshnessTimer?.cancel();
    _freshnessTimer = null;
  }

  RescueState _refreshFreshness(RescueState state) {
    final now = _clock.elapsedMilliseconds;
    final radarFresh =
        state.lastRadarValidAtMs != null &&
        now - state.lastRadarValidAtMs! <= radarFreshnessMs;
    final vitalsFresh =
        state.lastVitalsValidAtMs != null &&
        now - state.lastVitalsValidAtMs! <= vitalsFreshnessMs;
    final statusFresh =
        state.lastStatusValidAtMs != null &&
        now - state.lastStatusValidAtMs! <= statusFreshnessMs;
    if (radarFresh == state.radarFresh &&
        vitalsFresh == state.vitalsFresh &&
        statusFresh == state.statusFresh) {
      return state;
    }
    return state.copyWith(
      radarFresh: radarFresh,
      vitalsFresh: vitalsFresh,
      statusFresh: statusFresh,
      clearRadar: state.radar != null && !radarFresh,
      clearVitals: state.vitals != null && !vitalsFresh,
      clearStatus: state.deviceStatus != null && !statusFresh,
    );
  }

  ConnectionPhase _mapPhase(BleLinkPhase phase) {
    switch (phase) {
      case BleLinkPhase.disconnected:
        return ConnectionPhase.disconnected;
      case BleLinkPhase.connecting:
        return ConnectionPhase.connecting;
      case BleLinkPhase.validatingGatt:
        return ConnectionPhase.validatingGatt;
      case BleLinkPhase.initializingTelemetry:
        return ConnectionPhase.initializingTelemetry;
      case BleLinkPhase.ready:
        return ConnectionPhase.ready;
      case BleLinkPhase.disconnecting:
        return ConnectionPhase.disconnecting;
      case BleLinkPhase.error:
        return ConnectionPhase.error;
    }
  }

  void _emit(RescueState state) {
    if (_disposed || _controller.isClosed) {
      return;
    }
    _state = state;
    _controller.add(state);
  }
}
