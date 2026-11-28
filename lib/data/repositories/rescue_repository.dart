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
  Future<void> _writeChain = Future<void>.value();
  int _pendingWrites = 0;
  AssessmentRecord? _lastPersistedAssessment;
  static const _maxPendingWrites = 16;

  final _clock = Stopwatch()..start();
  final _controller = StreamController<RescueState>.broadcast();

  StreamSubscription<WifiLinkUpdate>? _linkSub;
  Timer? _freshnessTimer;
  bool _disposed = false;
  bool _foreground = true;
  int _acceptedGeneration = -1;

  RescueState _state = initialRescueState;
  RescueState get current => _state;
  Stream<RescueState> get state => _controller.stream;

  void start() {
    _linkSub = _telemetry.updates.listen(_onLink);
    _emit(_state.copyWith(endpoint: _telemetry.endpoint));
    unawaited(_restoreHistory());
  }

  void setEndpoint(Uri uri) {
    _telemetry.setEndpoint(uri);
    _emit(_state.copyWith(endpoint: uri, clearError: true));
  }

  Future<void> connect([Uri? uri]) {
    if (uri != null) {
      _telemetry.setEndpoint(uri);
      _emit(_state.copyWith(endpoint: uri, clearError: true));
    }
    return _telemetry.connect(uri);
  }

  Future<void> disconnect() => _telemetry.stop();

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

  Future<List<DetectionEvent>> loadDetectionHistory({
    int limit = 20,
    int offset = 0,
  }) async {
    if (_history.isReady) {
      try {
        return await _history.detections(limit: limit, offset: offset);
      } catch (error) {
        _noteStorageError(error);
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
    if (_history.isReady) {
      try {
        return await _history.assessments(limit: limit, offset: offset);
      } catch (error) {
        _noteStorageError(error);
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
    _foreground = foreground;
    _telemetry.setForeground(foreground);
    if (!foreground) {
      _alarm.setOutputsAllowed(false);
      unawaited(_alarm.stop());
    }
    unawaited(_reconcileMonitoring());
  }

  Future<void> dispose() async {
    _disposed = true;
    _freshnessTimer?.cancel();
    await _linkSub?.cancel();
    await _alarm.dispose();
    await _monitoring.dispose();
    await _telemetry.dispose();
    await _history.close();
    await _controller.close();
  }

  void _onLink(WifiLinkUpdate update) {
    if (_disposed) {
      return;
    }
    if (update.phase == WifiLinkPhase.connecting) {
      _acceptedGeneration = update.generation;
      _stopFreshness();
      _emit(
        _clearedSession(
          connection: ConnectionPhase.connecting,
          endpoint: update.endpoint,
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
      _emit(
        _state.copyWith(
          decodeRejectCount: _state.decodeRejectCount + 1,
          httpStatus: update.httpStatus,
          errorMessage: update.errorMessage,
          connection: mapWifiPhase(update.phase),
        ),
      );
      return;
    }

    if (update.phase == WifiLinkPhase.disconnected ||
        update.phase == WifiLinkPhase.disconnecting) {
      _stopFreshness();
      _emit(
        _clearedLive(
          _state.copyWith(
            connection: mapWifiPhase(update.phase),
            endpoint: update.endpoint,
            protocolCompatible: false,
            errorMessage: update.errorMessage,
            httpStatus: update.httpStatus,
            clearHttpStatus: update.httpStatus == null,
            monitoringActive: false,
          ),
        ),
      );
      unawaited(_reconcileMonitoring());
      _evaluateAssessment(_state, fromLiveNotification: false);
      return;
    }

    var next = _state.copyWith(
      connection: mapWifiPhase(update.phase),
      endpoint: update.endpoint,
      httpStatus: update.httpStatus,
      errorMessage: update.errorMessage,
      clearError: update.errorMessage == null,
      lastTelemetrySuccessAt: update.lastSuccessAt,
      nextRetryDelay: update.nextRetryDelay,
      clearNextRetry: update.nextRetryDelay == null,
    );

    final document = update.document;
    final refreshLive =
        document != null &&
        !update.duplicateSequence &&
        !update.obsoleteSequence;
    if (update.bootChanged) {
      next = next.copyWith(
        clearRadar: true,
        clearVitals: true,
        clearStatus: true,
        radarFresh: false,
        vitalsFresh: false,
        statusFresh: false,
        clearLastRadar: true,
        clearLastVitals: true,
        clearLastStatus: true,
        clearLiveHeartRate: true,
        clearLiveSpo2: true,
      );
    }
    if (refreshLive) {
      final now = _clock.elapsedMilliseconds;
      next = next.copyWith(
        deviceInfo: document.deviceInfo,
        radar: document.radar,
        vitals: document.vitals,
        deviceStatus: document.deviceStatus,
        protocolCompatible: true,
        lastRadarValidAtMs: now,
        radarFresh: true,
        lastStatusValidAtMs: now,
        statusFresh: true,
      );
      if (document.vitals != null) {
        next = next.copyWith(lastVitalsValidAtMs: now, vitalsFresh: true);
      }
      _startFreshness();
    }

    next = _refreshFreshness(next);
    final monitoring =
        _foreground &&
        (next.connection == ConnectionPhase.ready ||
            next.connection == ConnectionPhase.recovering);
    next = next.copyWith(monitoringActive: monitoring);
    _emit(next);
    unawaited(_reconcileMonitoring());
    _evaluateDetection(next, fromLiveNotification: refreshLive);
    _evaluateAssessment(_state, fromLiveNotification: refreshLive);
  }

  Future<void> _reconcileMonitoring() async {
    final want =
        _foreground &&
        (_state.connection == ConnectionPhase.ready ||
            _state.connection == ConnectionPhase.recovering);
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
      deviceId: WifiTransport.ssid,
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
    final created = result.newEvent;
    if (created != null) {
      _enqueueWrite(() => _history.upsertDetection(created));
    }
  }

  void _evaluateAssessment(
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
    _emit(
      _state.copyWith(
        assessmentPhase: result.phase,
        activeAssessment: result.active,
        clearActiveAssessment: result.active == null,
        latestAssessment: result.latest,
        recentAssessments: result.records,
        liveHeartRateBpm: result.liveHeartRateBpm,
        clearLiveHeartRate: result.liveHeartRateBpm == null,
        liveSpo2Percent: result.liveSpo2Percent,
        clearLiveSpo2: result.liveSpo2Percent == null,
        historicalHeartRateBpm: result.historicalHeartRateBpm,
        historicalSpo2Percent: result.historicalSpo2Percent,
        historicalMeasuredAt: result.historicalMeasuredAt,
      ),
    );
    final current = result.active ?? result.latest;
    if (current != null &&
        HistoryCodec.shouldPersistAssessment(
          previous: _lastPersistedAssessment,
          current: current,
        )) {
      _lastPersistedAssessment = current;
      _enqueueWrite(() => _history.upsertAssessment(current));
    }
  }

  Future<void> _restoreHistory() async {
    try {
      await _history.open();
      final detections = await _history.detections(limit: 100, offset: 0);
      final assessments = await _history.assessments(limit: 100, offset: 0);
      _detection.hydrate(detections);
      _assessment.hydrate(assessments);
      if (_disposed) {
        return;
      }
      _emit(
        _state.copyWith(
          databaseReady: _history.isReady,
          persistedDetectionCount: await _history.detectionCount(),
          persistedAssessmentCount: await _history.assessmentCount(),
          recentDetections: _detection.events,
          latestDetection: _detection.latestEvent,
          recentAssessments: _assessment.records,
          latestAssessment: _assessment.latest,
          alarmStatus: _detection.alarmStatus,
          assessmentPhase: AssessmentPhase.noContact,
          clearActiveAssessment: true,
          clearLiveHeartRate: true,
          clearLiveSpo2: true,
          clearStorageError: true,
        ),
      );
    } catch (error) {
      _noteStorageError(error);
    }
  }

  void _enqueueWrite(Future<void> Function() write) {
    if (_pendingWrites >= _maxPendingWrites) {
      _noteStorageError(StateError('history write backlog'));
      return;
    }
    _pendingWrites++;
    _writeChain = _writeChain.then((_) async {
      try {
        await write();
        if (!_disposed && _history.isReady) {
          _emit(
            _state.copyWith(
              databaseReady: true,
              persistedDetectionCount: await _history.detectionCount(),
              persistedAssessmentCount: await _history.assessmentCount(),
              clearStorageError: true,
            ),
          );
        }
      } catch (error) {
        _noteStorageError(error);
      } finally {
        _pendingWrites--;
      }
    });
  }

  void _noteStorageError(Object error) {
    if (_disposed) {
      return;
    }
    _emit(
      _state.copyWith(
        databaseReady: _history.isReady,
        storageError: error.toString(),
      ),
    );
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
    _freshnessTimer?.cancel();
    _freshnessTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (_disposed) {
        return;
      }
      final previousVitalsFresh = _state.vitalsFresh;
      final next = _refreshFreshness(_state);
      _emit(next);
      if (previousVitalsFresh && !next.vitalsFresh) {
        _evaluateAssessment(next, fromLiveNotification: false);
      }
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
