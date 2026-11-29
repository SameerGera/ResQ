import '../../data/models/assessment_record.dart';

export '../../data/models/assessment_record.dart' show AssessmentPhase;

const kExperimentalDisclaimer = 'Experimental. Not a medical diagnosis.';

enum ConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
  disconnecting,
  connectionLost,
}

enum RadarDetectionState {
  noTargetDetected,
  possibleTargetDetected,
  unavailable,
}

enum RadarMotionState { none, staticTarget, motionDetected, both }

enum SensorHealth { healthy, degraded, error, unavailable }

enum OpticalContactState {
  noContact,
  acquiring,
  validMeasurement,
  poorSignal,
  sensorError,
  unavailable,
}

enum MeasurementStatus {
  idle,
  stabilizing,
  measuring,
  valid,
  poorSignal,
  error,
  unavailable,
}

enum AlarmStatus { inactive, active, acknowledged }

enum StreamFreshness { fresh, stale, unavailable }

class RadarReading {
  const RadarReading({
    required this.detectionState,
    this.motionState,
    this.movingDistanceMeters,
    this.stationaryDistanceMeters,
    this.genericDistanceMeters,
    this.timestamp,
  });

  final RadarDetectionState detectionState;
  final RadarMotionState? motionState;
  final double? movingDistanceMeters;
  final double? stationaryDistanceMeters;
  final double? genericDistanceMeters;
  final DateTime? timestamp;
}

class VitalReading {
  const VitalReading({this.heartRateBpm, this.spo2Percent, this.timestamp});

  final double? heartRateBpm;
  final int? spo2Percent;
  final DateTime? timestamp;

  // The public backend exposes validity and individual readings, but no trend.
  List<int> get recentHeartRateSamples => const [];
}

typedef HistoryEntry = ({
  String id,
  String title,
  String deviceId,
  DateTime timestamp,
  RadarMotionState? motion,
  double? movingDistanceMeters,
  double? stationaryDistanceMeters,
  double? genericDistanceMeters,
  double? heartRateBpm,
  int? spo2Percent,
  DateTime? measuredAt,
  String? assessmentStage,
});

class RescueState {
  const RescueState({
    required this.connectionState,
    required this.ssid,
    required this.endpoint,
    required this.monitoringActive,
    required this.radarReading,
    required this.radarHealth,
    required this.opticalContactState,
    required this.contactLabel,
    required this.opticalHealth,
    required this.vitalReading,
    required this.historicalVitals,
    required this.measurementStatus,
    required this.currentAssessmentState,
    required this.alarmState,
    required this.radarStreamFreshness,
    required this.opticalStreamFreshness,
    required this.errors,
    this.firmwareVersion,
    this.alarmTimestamp,
    this.retainedDetectionTimestamp,
    this.lastValidPacketTime,
    this.nextRetryDelay,
  });

  final ConnectionStatus connectionState;
  final String ssid;
  final Uri endpoint;
  final String? firmwareVersion;
  final bool monitoringActive;
  final RadarReading radarReading;
  final SensorHealth radarHealth;
  final OpticalContactState opticalContactState;
  final String contactLabel;
  final SensorHealth opticalHealth;
  final VitalReading vitalReading;
  final VitalReading historicalVitals;
  final MeasurementStatus measurementStatus;
  final AssessmentPhase currentAssessmentState;
  final AlarmStatus alarmState;
  final DateTime? alarmTimestamp;
  final DateTime? retainedDetectionTimestamp;
  final DateTime? lastValidPacketTime;
  final StreamFreshness radarStreamFreshness;
  final StreamFreshness opticalStreamFreshness;
  final Duration? nextRetryDelay;
  final Map<String, String> errors;

  bool get isConnected => connectionState == ConnectionStatus.connected;
  bool get canConnect =>
      connectionState == ConnectionStatus.disconnected ||
      connectionState == ConnectionStatus.connectionLost;
  bool get canDisconnect =>
      !canConnect && connectionState != ConnectionStatus.disconnecting;
  bool get hasAnyStaleStream =>
      radarStreamFreshness == StreamFreshness.stale ||
      opticalStreamFreshness == StreamFreshness.stale;
}
