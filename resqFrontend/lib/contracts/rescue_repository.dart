import 'package:flutter/foundation.dart';

/// Advertised BLE device name specified by the ResQsense product specification.
const String kResQsenseAdvertisedName = 'ResQsense-01';

/// Permanent operational disclaimer displayed across the application.
const String kExperimentalDisclaimer = 'Experimental. Not a medical diagnosis.';

enum ConnectionStatus {
  disconnected,
  connecting,
  connectedAwaitingTelemetry,
  connected,
  reconnecting,
  connectionLost,
}

enum RadarDetectionState {
  noTargetDetected,
  possibleTargetDetected,
  unavailable,
}

enum RadarMotionState {
  none,
  staticTarget,
  motionDetected,
}

enum SensorHealth {
  healthy,
  degraded,
  error,
  unavailable,
}

enum OpticalContactState {
  noContact,
  acquiring,
  validMeasurement,
  poorSignal,
  sensorError,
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

enum AssessmentState {
  idle,
  radarAlertActive,
  awaitingOpticalContact,
  acquiringVitals,
  assessmentRecorded,
  sensorUnavailable,
}

enum AlarmStatus {
  inactive,
  active,
  acknowledged,
}

enum StreamFreshness {
  fresh,
  stale,
  unavailable,
}

@immutable
class RescueDevice {
  const RescueDevice({
    required this.id,
    required this.name,
    this.rssiDbm,
    this.batteryPercent,
    this.firmwareVersion,
  });

  final String id;
  final String name;
  final int? rssiDbm;
  final int? batteryPercent;
  final String? firmwareVersion;

  bool get isRecognizedResQsense => name.trim() == kResQsenseAdvertisedName;
}

@immutable
class RadarReading {
  const RadarReading({
    required this.detectionState,
    this.motionState,
    this.distanceMeters,
    this.episodeId,
    this.timestamp,
  });

  final RadarDetectionState detectionState;
  final RadarMotionState? motionState;
  final double? distanceMeters;
  final int? episodeId;
  final DateTime? timestamp;

  static const RadarReading unavailable = RadarReading(
    detectionState: RadarDetectionState.unavailable,
  );
}

@immutable
class VitalReading {
  const VitalReading({
    this.heartRateBpm,
    this.spo2Percent,
    this.signalQualityLabel,
    this.timestamp,
    this.recentHeartRateSamples = const <int>[],
  });

  /// Null when no valid measurement is available. Never fabricated as zero.
  final int? heartRateBpm;

  /// Null when no valid SpO2 measurement is supplied. Never fabricated as zero.
  final int? spo2Percent;

  /// Backend-supplied quality description if available (e.g., "Good", "Poor").
  final String? signalQualityLabel;

  /// Timestamp of the last valid optical measurement.
  final DateTime? timestamp;

  /// Optional recent valid BPM readings supplied during an active measurement
  /// for rendering the single compact heart-rate trend line.
  final List<int> recentHeartRateSamples;

  static const VitalReading empty = VitalReading();
}

@immutable
class RecoverableError {
  const RecoverableError({
    required this.code,
    required this.message,
    required this.timestamp,
  });

  final String code;
  final String message;
  final DateTime timestamp;
}

@immutable
class DetectionEvent {
  const DetectionEvent({
    required this.id,
    required this.deviceId,
    required this.timestamp,
    required this.radarState,
    this.isActive = false,
    this.radarMotionState,
    this.radarDistanceMeters,
    this.opticalContactState,
    this.heartRateBpm,
    this.spo2Percent,
    this.assessmentState,
    this.alarmStatus,
    this.alarmAcknowledgedAt,
  });

  final String id;
  final String deviceId;
  final DateTime timestamp;
  final bool isActive;
  final RadarDetectionState radarState;
  final RadarMotionState? radarMotionState;
  final double? radarDistanceMeters;
  final OpticalContactState? opticalContactState;
  final int? heartRateBpm;
  final int? spo2Percent;
  final AssessmentState? assessmentState;
  final AlarmStatus? alarmStatus;
  final DateTime? alarmAcknowledgedAt;
}

@immutable
class RescueState {
  const RescueState({
    required this.connectionState,
    required this.monitoringActive,
    required this.radarReading,
    required this.radarHealth,
    required this.opticalContactState,
    required this.opticalHealth,
    required this.vitalReading,
    required this.measurementStatus,
    required this.currentAssessmentState,
    required this.alarmState,
    required this.radarStreamFreshness,
    required this.opticalStreamFreshness,
    this.connectedDevice,
    this.alarmTimestamp,
    this.retainedDetectionTimestamp,
    this.lastValidPacketTime,
    this.recoverableError,
  });

  factory RescueState.initial() {
    return const RescueState(
      connectionState: ConnectionStatus.disconnected,
      connectedDevice: null,
      monitoringActive: false,
      radarReading: RadarReading.unavailable,
      radarHealth: SensorHealth.unavailable,
      opticalContactState: OpticalContactState.noContact,
      opticalHealth: SensorHealth.unavailable,
      vitalReading: VitalReading.empty,
      measurementStatus: MeasurementStatus.unavailable,
      currentAssessmentState: AssessmentState.idle,
      alarmState: AlarmStatus.inactive,
      alarmTimestamp: null,
      retainedDetectionTimestamp: null,
      lastValidPacketTime: null,
      radarStreamFreshness: StreamFreshness.unavailable,
      opticalStreamFreshness: StreamFreshness.unavailable,
      recoverableError: null,
    );
  }

  final ConnectionStatus connectionState;
  final RescueDevice? connectedDevice;
  final bool monitoringActive;
  final RadarReading radarReading;
  final SensorHealth radarHealth;
  final OpticalContactState opticalContactState;
  final SensorHealth opticalHealth;
  final VitalReading vitalReading;
  final MeasurementStatus measurementStatus;
  final AssessmentState currentAssessmentState;
  final AlarmStatus alarmState;
  final DateTime? alarmTimestamp;

  /// Preserved timestamp of the active/most recent detection episode even
  /// after the operator rotates the stick away from radar pointing (V11).
  final DateTime? retainedDetectionTimestamp;

  final DateTime? lastValidPacketTime;
  final StreamFreshness radarStreamFreshness;
  final StreamFreshness opticalStreamFreshness;
  final RecoverableError? recoverableError;

  bool get isConnected =>
      connectionState == ConnectionStatus.connected ||
      connectionState == ConnectionStatus.connectedAwaitingTelemetry;

  bool get hasAnyStaleStream =>
      radarStreamFreshness == StreamFreshness.stale ||
      opticalStreamFreshness == StreamFreshness.stale;
}

/// Planned integration contract from FRONTEND_CONTRACT.md.
/// Implemented in CP-07 once CP-01..CP-06 are complete.
abstract class RescueRepository {
  Stream<RescueState> get state;

  Stream<List<RescueDevice>> scanDevices();

  Future<void> connect(String deviceId);

  Future<void> startMonitoring();

  Future<void> stopMonitoring();

  Future<void> acknowledgeAlarm();

  Future<void> disconnect();

  Future<List<DetectionEvent>> getHistory();
}