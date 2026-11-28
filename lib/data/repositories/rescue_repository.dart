import 'dart:async';

import '../../core/protocol/wifi_transport.dart';
import '../../domain/assessment_engine.dart';
import '../../domain/detection_engine.dart';
import '../../services/alarm_service.dart';
import '../../services/monitoring_service.dart';
import '../../services/wifi_telemetry_service.dart';
import '../history/history_codec.dart';
import '../history/history_store.dart';
import '../history/sqlite_history_store.dart';
import '../models/assessment_record.dart';
import '../models/detection_event.dart';
import '../models/rescue_state.dart';
import '../models/sensor_packets.dart';

/// Application-level owner of Wi-Fi telemetry, detection, and alerts.
final class RescueRepository {
  RescueRepository({
    WifiTelemetryService? telemetry,
    DetectionEngine? detectionEngine,
    AssessmentEngine? assessmentEngine,
    AlarmService? alarmService,
    MonitoringService? monitoringService,
    HistoryStore? history,
  }) : _telemetry = telemetry ?? WifiTelemetryService(),
       _history = history ?? SqliteHistoryStore() {
    _detection = detectionEngine ?? DetectionEngine();
    _assessment = assessmentEngine ?? AssessmentEngine();
    _alarm = alarmService ?? AlarmService();
    _monitoring = monitoringService ?? MonitoringService();
  }

  /// Provisional: 1 Hz poll; 2 s radar window allows one missed document.
  static const radarFreshnessMs = 2000;
  static const vitalsFreshnessMs = 3000;
  static const statusFreshnessMs = 3000;

  final WifiTelemetryService _telemetry;
  late final DetectionEngine _detection;
  late final AssessmentEngine _assessment;
  late final AlarmService _alarm;
  late final MonitoringService _monitoring;
  final HistoryStore _history;
  Future<void>? _restore;
  Future<void>? _writer;
  final _writes = <String, Future<void> Function()>{};
  AssessmentRecord? _lastQueuedAssessment;
  static const _maxPendingWrites = 16;
  static const _historyStartupLimit = Duration(seconds: 2);
  bool _historyStartupExpired = false;
  bool _connectPending = false;
  int _connectIntent = 0;
  int _alarmRevision = 0;

  final _clock = Stopwatch()..start();
  final _controller = StreamController<RescueState>.broadcast();

  StreamSubscription<WifiLinkUpdate>? _linkSub;
  Timer? _freshnessTimer;
  bool _disposed = false;
  bool _foreground = true;

  RescueState _state = initialRescueState;
  RescueState get current => _state;
  Stream<RescueState> get state => _controller.stream;

  void start() {
    if (_disposed || _restore != null) return;
    _linkSub = _telemetry.updates.listen(_onLink);
    _emit(_state.copyWith(endpoint: _telemetry.endpoint));
    _restore = _restoreHistory();
  }

  void setEndpoint(Uri uri) {
    final valid = WifiTransport.isApprovedEndpoint(uri);
    _emit(
      _state.copyWith(
        clearError: valid,
        errorMessage: valid
            ? null
            : 'Use the approved telemetry URL: ${_telemetry.endpoint}',
      ),
    );
  }

  Future<void> connect([Uri? uri]) async {
    if (_disposed) return;
    if (uri != null && !WifiTransport.isApprovedEndpoint(uri)) {
      setEndpoint(uri);
      return;
    }
    if (_connectPending ||
        (_state.connection != ConnectionPhase.disconnected &&
            _state.connection != ConnectionPhase.error)) {
      return;
    }
    start();
    final intent = ++_connectIntent;
    _connectPending = true;
    _emit(
      _clearedSession(
        connection: ConnectionPhase.connecting,
        endpoint: _telemetry.endpoint,
        clearError: true,
      ),
    );
    if (!_historyStartupExpired) {
      await _restore!.timeout(
        _historyStartupLimit,
        onTimeout: () {
          if (_disposed || intent != _connectIntent) return;
          _historyStartupExpired = true;
          _noteStorageError('History restore timed out');
        },
      );
    }
    if (_disposed || intent != _connectIntent) return;
    _connectPending = false;
    await _telemetry.connect();
  }

  Future<void> disconnect() async {
    if (_disposed) return;
    _connectIntent++;
    _connectPending = false;
    final stop = _telemetry.stop();
    _endMonitoring(
      _clearedSession(
        connection: ConnectionPhase.disconnected,
        endpoint: _telemetry.endpoint,
        clearError: true,
      ),
    );
    await stop;
  }

  Future<void> acknowledgeAlarm() {
    _alarmRevision++;
    _detection.acknowledge();
    _emit(
      _state.copyWith(
        alarmStatus: _detection.alarmStatus,
        clearAudioError: true,
        clearVibrationError: true,
      ),
    );
    return _alarm.stop();
  }

  List<DetectionEvent> getHistory() => _detection.events;

  Future<List<DetectionEvent>> loadDetectionHistory({
    int limit = 20,
    int offset = 0,
  }) async {
    RangeError.checkNotNegative(offset, 'offset');
    RangeError.checkValueInInterval(limit, 0, 100, 'limit');
    if (limit == 0) return [];
    if (_history.isReady) {
      try {
        return await _history.detections(limit: limit, offset: offset);
      } catch (_) {
        _noteStorageError('Could not read detection history');
      }
    }
    final items = [..._detection.events]
      ..sort(
        (a, b) => HistoryCodec.compareObserved(
          a.observedAt,
          a.id,
          b.observedAt,
          b.id,
        ),
      );
    return items.skip(offset).take(limit).toList();
  }

  Future<List<AssessmentRecord>> loadAssessmentHistory({
    int limit = 20,
    int offset = 0,
  }) async {
    RangeError.checkNotNegative(offset, 'offset');
    RangeError.checkValueInInterval(limit, 0, 100, 'limit');
    if (limit == 0) return [];
    if (_history.isReady) {
      try {
        return await _history.assessments(limit: limit, offset: offset);
      } catch (_) {
        _noteStorageError('Could not read assessment history');
      }
    }
    final items = [..._assessment.records]
      ..sort(
        (a, b) => HistoryCodec.compareObserved(
          a.observedAt,
          a.id,
          b.observedAt,
          b.id,
        ),
      );
    return items.skip(offset).take(limit).toList();
  }

  void setForeground(bool foreground) {
    if (_disposed || foreground == _foreground) return;
    _foreground = foreground;
    _telemetry.setForeground(foreground);
    if (!foreground) {
      _endMonitoring(_clearedLive(_state));
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    final interrupted = _assessment.interrupt();
    if (interrupted != null) _persistAssessment(interrupted);
    _disposed = true;
    _stopFreshness();
    await Future.wait([
      if (_linkSub != null) _linkSub!.cancel(),
      _alarm.dispose(),
      _monitoring.dispose(),
      _telemetry.dispose(),
      _closeHistory(),
    ]);
    await _controller.close();
  }

  Future<void> _closeHistory() async {
    try {
      await _restore;
      await _writer;
      await _history.close();
    } catch (_) {
      // Disposal must not throw into the widget lifecycle.
    }
  }

  void _endMonitoring(RescueState state) {
    _stopFreshness();
    _interruptAssessment();
    _emit(_withAssessment(_withMonitoring(state), fromLiveNotification: false));
  }

  void _interruptAssessment() {
    final interrupted = _assessment.interrupt();
    if (interrupted != null) _persistAssessment(interrupted);
  }

  void _onLink(WifiLinkUpdate update) {
    if (_disposed ||
        !_foreground ||
        update.generation != _telemetry.generation) {
      return;
    }
    if (update.duplicateSequence || update.obsoleteSequence) return;
    if (update.phase == WifiLinkPhase.connecting) {
      _endMonitoring(
        _clearedSession(
          connection: ConnectionPhase.connecting,
          endpoint: update.endpoint,
          clearError: true,
        ),
      );
      return;
    }

    if (update.phase == WifiLinkPhase.disconnected ||
        update.phase == WifiLinkPhase.disconnecting) {
      return;
    }

    var next = _state.copyWith(
      connection: mapWifiPhase(update.phase),
      endpoint: update.endpoint,
      httpStatus: update.httpStatus,
      clearHttpStatus: update.httpStatus == null,
      errorMessage: update.errorMessage,
      clearError: update.errorMessage == null,
      lastTelemetrySuccessAt: update.lastSuccessAt,
      nextRetryDelay: update.nextRetryDelay,
      clearNextRetry: update.nextRetryDelay == null,
      protocolCompatible: update.decodeRejected ? false : null,
      decodeRejectCount:
          _state.decodeRejectCount + (update.decodeRejected ? 1 : 0),
    );

    final document = update.document;
    if (update.bootChanged) {
      _interruptAssessment();
      if (_state.deviceInfo != null) {
        _alarmRevision++;
        unawaited(_alarm.stop());
      }
      next = _clearedLive(next);
    }
    if (document != null) {
      final now = _clock.elapsedMilliseconds;
      final radar = document.radar;
      final radarAvailable =
          radar != null && radar.presence != RadarPresence.unavailable;
      final vitalsAvailable =
          document.vitals != null &&
          document.deviceStatus.opticalHealth == SensorHealth.ok;
      next = next.copyWith(
        deviceInfo: document.deviceInfo,
        radar: radar,
        clearRadar: !radarAvailable,
        vitals: document.vitals,
        clearVitals: !vitalsAvailable,
        deviceStatus: document.deviceStatus,
        protocolCompatible: !document.hasInvalidSensor,
        lastRadarValidAtMs: now,
        clearLastRadar: !radarAvailable,
        radarFresh: radarAvailable,
        lastVitalsValidAtMs: now,
        clearLastVitals: !vitalsAvailable,
        vitalsFresh: vitalsAvailable,
        lastStatusValidAtMs: now,
        statusFresh: true,
      );
      _startFreshness();
    }

    next = _withMonitoring(_refreshFreshness(next));
    final detection = document == null ? null : _evaluateDetection(next);
    if (detection != null) {
      next = next.copyWith(
        alarmStatus: detection.alarmStatus,
        latestDetection: detection.latestEvent,
        recentDetections: detection.events,
      );
    }
    _emit(_withAssessment(next, fromLiveNotification: document != null));
    if (detection?.newEvent case final event?) {
      unawaited(_playAlarm());
      _enqueueWrite('d:${event.id}', () => _history.upsertDetection(event));
    }
  }

  RescueState _withMonitoring(RescueState state) {
    final want =
        _foreground &&
        (state.connection == ConnectionPhase.ready ||
            state.connection == ConnectionPhase.recovering);
    if (!want && _state.monitoringActive) _alarmRevision++;
    _alarm.setOutputsAllowed(want);
    unawaited(_monitoring.setDesired(want));
    return state.copyWith(monitoringActive: want);
  }

  DetectionProcessResult _evaluateDetection(RescueState state) {
    return _detection.evaluate(
      monitoringActive: state.monitoringActive,
      connection: state.connection,
      deviceId: WifiTransport.ssid,
      bootIdentifier: state.deviceInfo?.bootIdentifier,
      radarFresh: state.radarFresh,
      radar: state.radar,
      fromLiveNotification: true,
    );
  }

  RescueState _withAssessment(
    RescueState state, {
    required bool fromLiveNotification,
  }) {
    final result = _assessment.evaluate(
      monitoringActive: state.monitoringActive,
      connection: state.connection,
      deviceId: WifiTransport.ssid,
      bootIdentifier: state.deviceInfo?.bootIdentifier,
      vitalsFresh: state.vitalsFresh,
      vitals: state.vitals,
      fromLiveNotification: fromLiveNotification,
      unconfirmedDetectionEventId: state.latestDetection?.id,
    );
    final interrupted = result.interrupted;
    if (interrupted != null) _persistAssessment(interrupted);
    final current = result.active ?? result.latest;
    if (fromLiveNotification && state.vitalsFresh && current != null) {
      _persistAssessment(current);
    }
    return state.copyWith(
      assessmentPhase: result.phase,
      activeAssessment: result.active,
      clearActiveAssessment: result.active == null,
      latestAssessment: result.latest,
      recentAssessments: result.records,
      liveHeartRateBpm: result.liveHeartRateBpm,
      clearLiveHeartRate: result.liveHeartRateBpm == null,
      liveSpo2Percent: result.liveSpo2Percent,
      clearLiveSpo2: result.liveSpo2Percent == null,
      replaceHistorical: true,
      historicalHeartRateBpm: result.historicalHeartRateBpm,
      historicalSpo2Percent: result.historicalSpo2Percent,
      historicalMeasuredAt: result.historicalMeasuredAt,
    );
  }

  Future<void> _restoreHistory() async {
    try {
      await _history.open();
      final detectionCount = await _history.detectionCount();
      final assessmentCount = await _history.assessmentCount();
      final detections = await _history.detections(
        limit: _detection.capacity,
        offset: detectionCount > _detection.capacity
            ? detectionCount - _detection.capacity
            : 0,
      );
      final assessments = await _history.assessments(
        limit: _assessment.capacity,
        offset: assessmentCount > _assessment.capacity
            ? assessmentCount - _assessment.capacity
            : 0,
      );
      if (_disposed) return;
      if (!_historyStartupExpired) {
        _detection.hydrate(detections);
        _assessment.hydrate(assessments);
      }
      _emit(
        _state.copyWith(
          databaseReady: _history.isReady,
          persistedDetectionCount: detectionCount,
          persistedAssessmentCount: assessmentCount,
          recentDetections: _detection.events,
          latestDetection: _detection.latestEvent,
          recentAssessments: _assessment.records,
          latestAssessment: _assessment.latest,
          alarmStatus: _detection.alarmStatus,
        ),
      );
    } catch (_) {
      _noteStorageError('Could not restore local history');
    }
  }

  void _persistAssessment(AssessmentRecord record) {
    if (!HistoryCodec.shouldPersistAssessment(
      previous: _lastQueuedAssessment,
      current: record,
    )) {
      return;
    }
    final queued = _enqueueWrite('a:${record.id}', () async {
      try {
        await _history.upsertAssessment(record);
      } catch (_) {
        if (identical(_lastQueuedAssessment, record)) {
          _lastQueuedAssessment = null;
        }
        rethrow;
      }
    });
    if (queued) _lastQueuedAssessment = record;
  }

  bool _enqueueWrite(String key, Future<void> Function() write) {
    if (!_writes.containsKey(key) && _writes.length >= _maxPendingWrites - 1) {
      scheduleMicrotask(
        () => _noteStorageError(
          'History backlog exceeded. Some records are only in memory.',
        ),
      );
      return false;
    }
    _writes[key] = write;
    _writer ??= Future<void>.microtask(_drainWrites);
    return true;
  }

  Future<void> _drainWrites() async {
    await _restore;
    while (_writes.isNotEmpty) {
      final write = _writes.remove(_writes.keys.first)!;
      try {
        await write();
      } catch (_) {
        _noteStorageError(
          'Could not save local history. Some records are only in memory.',
        );
        continue;
      }
      if (_disposed) continue;
      try {
        final detections = await _history.detectionCount();
        final assessments = await _history.assessmentCount();
        _emit(
          _state.copyWith(
            databaseReady: true,
            persistedDetectionCount: detections,
            persistedAssessmentCount: assessments,
          ),
        );
      } catch (_) {
        _noteStorageError('Could not refresh local history counts');
      }
    }
    _writer = null;
  }

  void _noteStorageError(String message) {
    if (_disposed) {
      return;
    }
    _emit(
      _state.copyWith(databaseReady: _history.isReady, storageError: message),
    );
  }

  Future<void> _playAlarm() async {
    final revision = ++_alarmRevision;
    final output = await _alarm.playDetectionAlert();
    if (_disposed || revision != _alarmRevision) {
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
    required Uri endpoint,
    bool clearError = false,
  }) {
    return _state.copyWith(
      connection: connection,
      endpoint: endpoint,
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
      clearHttpStatus: true,
      clearNextRetry: true,
      clearLastTelemetrySuccess: connection == ConnectionPhase.disconnected,
      clearLiveHeartRate: true,
      clearLiveSpo2: true,
      assessmentPhase: AssessmentPhase.staleUnavailable,
      clearActiveAssessment: true,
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
      clearLiveHeartRate: true,
      clearLiveSpo2: true,
    );
  }

  void _startFreshness() {
    if (_freshnessTimer != null) return;
    _freshnessTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (_disposed) {
        return;
      }
      final previousVitalsFresh = _state.vitalsFresh;
      var next = _refreshFreshness(_state);
      if (identical(next, _state)) return;
      if (previousVitalsFresh && !next.vitalsFresh) {
        next = _withAssessment(next, fromLiveNotification: false);
      }
      _emit(next);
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

  void _emit(RescueState state) {
    if (_disposed || _controller.isClosed) {
      return;
    }
    _state = state;
    _controller.add(state);
  }
}
