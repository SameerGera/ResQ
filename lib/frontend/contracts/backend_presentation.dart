import '../../data/models/assessment_record.dart';
import '../../data/models/detection_event.dart' as detection;
import '../../data/models/rescue_state.dart' as backend;
import '../../data/models/sensor_packets.dart' as sensor;
import 'presentation_state.dart' as view;

view.RescueState presentRescueState(backend.RescueState state) {
  final radar = state.radar;
  final radarHealth = state.statusFresh
      ? state.deviceStatus?.radarHealth
      : null;
  final opticalHealth = state.statusFresh
      ? state.deviceStatus?.opticalHealth
      : null;
  final ready = state.isReady;
  final vitalsFresh = ready && state.vitalsFresh;
  final phase = state.assessmentPhase;
  final optical = viewOptical(phase, opticalHealth, vitalsFresh);
  final live = optical == view.OpticalContactState.validMeasurement;
  return view.RescueState(
    connectionState: switch (state.connection) {
      backend.ConnectionPhase.disconnected =>
        view.ConnectionStatus.disconnected,
      backend.ConnectionPhase.connecting ||
      backend.ConnectionPhase.validatingGatt ||
      backend.ConnectionPhase.initializingTelemetry =>
        view.ConnectionStatus.connecting,
      backend.ConnectionPhase.ready => view.ConnectionStatus.connected,
      backend.ConnectionPhase.recovering => view.ConnectionStatus.reconnecting,
      backend.ConnectionPhase.disconnecting =>
        view.ConnectionStatus.disconnecting,
      backend.ConnectionPhase.error => view.ConnectionStatus.connectionLost,
    },
    ssid: state.ssid,
    endpoint: state.endpoint,
    firmwareVersion: state.deviceInfo?.firmwareVersion,
    monitoringActive: state.monitoringActive,
    radarReading: view.RadarReading(
      detectionState: switch (state.presence) {
        sensor.RadarPresence.detected =>
          view.RadarDetectionState.possibleTargetDetected,
        sensor.RadarPresence.notDetected =>
          view.RadarDetectionState.noTargetDetected,
        sensor.RadarPresence.unavailable =>
          view.RadarDetectionState.unavailable,
      },
      motionState: _motion(ready && state.radarFresh ? radar?.target : null),
      movingDistanceMeters: state.presence == sensor.RadarPresence.detected
          ? _meters(radar?.movingDistanceCm)
          : null,
      stationaryDistanceMeters: state.presence == sensor.RadarPresence.detected
          ? _meters(radar?.stationaryDistanceCm)
          : null,
      genericDistanceMeters:
          state.presence == sensor.RadarPresence.detected &&
              radar?.genericPresence == sensor.GenericRadarPresence.present
          ? _meters(radar?.genericDistanceCm)
          : null,
      timestamp: ready && state.radarFresh
          ? state.lastTelemetrySuccessAt
          : null,
    ),
    radarHealth: _health(radarHealth),
    opticalContactState: optical,
    contactLabel: switch (vitalsFresh ? state.vitals?.contact : null) {
      sensor.OpticalContactState.noContact => 'No optical contact',
      sensor.OpticalContactState.candidate => 'Contact candidate',
      sensor.OpticalContactState.confirmed => 'Contact confirmed',
      _ => 'Unavailable',
    },
    opticalHealth: _health(opticalHealth),
    vitalReading: view.VitalReading(
      heartRateBpm: live ? state.liveHeartRateBpm : null,
      spo2Percent: live ? state.liveSpo2Percent : null,
      timestamp: state.historicalMeasuredAt,
    ),
    historicalVitals: view.VitalReading(
      heartRateBpm: state.historicalHeartRateBpm,
      spo2Percent: state.historicalSpo2Percent,
      timestamp: state.historicalMeasuredAt,
    ),
    measurementStatus: switch (optical) {
      view.OpticalContactState.acquiring =>
        phase == AssessmentPhase.contactCandidate
            ? view.MeasurementStatus.stabilizing
            : view.MeasurementStatus.measuring,
      view.OpticalContactState.validMeasurement => view.MeasurementStatus.valid,
      view.OpticalContactState.poorSignal => view.MeasurementStatus.poorSignal,
      view.OpticalContactState.sensorError => view.MeasurementStatus.error,
      view.OpticalContactState.noContact => view.MeasurementStatus.idle,
      view.OpticalContactState.unavailable =>
        view.MeasurementStatus.unavailable,
    },
    currentAssessmentState: optical == view.OpticalContactState.sensorError
        ? AssessmentPhase.sensorError
        : optical == view.OpticalContactState.unavailable
        ? AssessmentPhase.staleUnavailable
        : phase,
    alarmState: switch (state.alarmStatus) {
      detection.AlarmStatus.idle => view.AlarmStatus.inactive,
      detection.AlarmStatus.unacknowledged => view.AlarmStatus.active,
      detection.AlarmStatus.acknowledged => view.AlarmStatus.acknowledged,
    },
    alarmTimestamp: state.alarmStatus == detection.AlarmStatus.unacknowledged
        ? state.latestDetection?.observedAt
        : null,
    retainedDetectionTimestamp: state.latestDetection?.observedAt,
    lastValidPacketTime: state.lastTelemetrySuccessAt,
    radarStreamFreshness: _freshness(
      ready && state.radarFresh,
      state.lastRadarValidAtMs,
      radarHealth,
    ),
    opticalStreamFreshness: _freshness(
      vitalsFresh,
      state.lastVitalsValidAtMs,
      opticalHealth,
    ),
    nextRetryDelay: state.nextRetryDelay,
    errors: {
      if (state.errorMessage case final message?) 'Network': message,
      if (state.audioError case final message?) 'Audio': message,
      if (state.vibrationError case final message?) 'Vibration': message,
      if (state.storageError case final message?) 'Storage': message,
    },
  );
}

view.OpticalContactState viewOptical(
  AssessmentPhase phase,
  sensor.SensorHealth? health,
  bool fresh,
) {
  if (health == sensor.SensorHealth.error ||
      phase == AssessmentPhase.sensorError) {
    return view.OpticalContactState.sensorError;
  }
  if (!fresh) return view.OpticalContactState.unavailable;
  return switch (phase) {
    AssessmentPhase.noContact ||
    AssessmentPhase.contactEnded => view.OpticalContactState.noContact,
    AssessmentPhase.contactCandidate ||
    AssessmentPhase.acquiring => view.OpticalContactState.acquiring,
    AssessmentPhase.validMeasurement =>
      view.OpticalContactState.validMeasurement,
    AssessmentPhase.poorSignal => view.OpticalContactState.poorSignal,
    AssessmentPhase.staleUnavailable => view.OpticalContactState.unavailable,
    AssessmentPhase.sensorError => view.OpticalContactState.sensorError,
  };
}

view.HistoryEntry presentDetection(detection.DetectionEvent event) => (
  id: 'radar:${event.id}',
  title: 'Possible target detected',
  deviceId: event.deviceId,
  timestamp: event.observedAt,
  motion: _motion(event.target),
  movingDistanceMeters: _meters(event.movingDistanceCm),
  stationaryDistanceMeters: _meters(event.stationaryDistanceCm),
  genericDistanceMeters: event.genericPresence == true
      ? _meters(event.genericDistanceCm)
      : null,
  heartRateBpm: null,
  spo2Percent: null,
  measuredAt: null,
  assessmentStage: null,
);

view.HistoryEntry presentAssessment(AssessmentRecord record) => (
  id: 'optical:${record.id}',
  title: 'Optical assessment',
  deviceId: record.deviceId,
  timestamp: record.observedAt,
  motion: null,
  movingDistanceMeters: null,
  stationaryDistanceMeters: null,
  genericDistanceMeters: null,
  heartRateBpm: record.latestValidHeartRateBpm,
  spo2Percent: record.latestValidSpo2Percent,
  measuredAt: record.lastValidMeasurementAt,
  assessmentStage: switch (record.completion) {
    AssessmentCompletion.completed => 'Contact ended',
    AssessmentCompletion.interrupted => 'Interrupted',
    AssessmentCompletion.active => 'Last saved during contact',
    AssessmentCompletion.none => 'Recorded',
  },
);

double? _meters(int? centimeters) =>
    centimeters == null ? null : centimeters / 100;

view.RadarMotionState? _motion(sensor.TargetState? target) => switch (target) {
  sensor.TargetState.moving => view.RadarMotionState.motionDetected,
  sensor.TargetState.stationary => view.RadarMotionState.staticTarget,
  sensor.TargetState.both => view.RadarMotionState.both,
  sensor.TargetState.noTarget => view.RadarMotionState.none,
  _ => null,
};

view.SensorHealth _health(sensor.SensorHealth? health) => switch (health) {
  sensor.SensorHealth.ok => view.SensorHealth.healthy,
  sensor.SensorHealth.initializing ||
  sensor.SensorHealth.stale => view.SensorHealth.degraded,
  sensor.SensorHealth.error => view.SensorHealth.error,
  _ => view.SensorHealth.unavailable,
};

view.StreamFreshness _freshness(
  bool fresh,
  int? lastAccepted,
  sensor.SensorHealth? health,
) {
  if (fresh) return view.StreamFreshness.fresh;
  if (health == sensor.SensorHealth.stale || lastAccepted != null) {
    return view.StreamFreshness.stale;
  }
  return view.StreamFreshness.unavailable;
}
