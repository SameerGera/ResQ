import 'package:flutter/foundation.dart';

import '../../core/protocol/wifi_transport.dart';
import '../../services/wifi_telemetry_service.dart';
import 'assessment_record.dart';
import 'detection_event.dart';
import 'sensor_packets.dart';

enum ConnectionPhase {
  disconnected,
  connecting,
  recovering,
  validatingGatt,
  initializingTelemetry,
  ready,
  disconnecting,
  error,
}

@immutable
final class RescueState {
  const RescueState({
    required this.connection,
    required this.endpoint,
    this.ssid = WifiTransport.ssid,
    this.httpStatus,
    this.protocolCompatible = false,
    this.deviceInfo,
    this.radar,
    this.vitals,
    this.deviceStatus,
    this.radarFresh = false,
    this.vitalsFresh = false,
    this.statusFresh = false,
    this.lastRadarValidAtMs,
    this.lastVitalsValidAtMs,
    this.lastStatusValidAtMs,
    this.decodeRejectCount = 0,
    this.monitoringActive = false,
    this.alarmStatus = AlarmStatus.idle,
    this.latestDetection,
    this.recentDetections = const [],
    this.audioError,
    this.vibrationError,
    this.errorMessage,
    this.assessmentPhase = AssessmentPhase.noContact,
    this.activeAssessment,
    this.latestAssessment,
    this.recentAssessments = const [],
    this.liveHeartRateBpm,
    this.liveSpo2Percent,
    this.historicalHeartRateBpm,
    this.historicalSpo2Percent,
    this.historicalMeasuredAt,
    this.lastTelemetrySuccessAt,
    this.nextRetryDelay,
    this.databaseReady = false,
    this.persistedDetectionCount = 0,
    this.persistedAssessmentCount = 0,
    this.storageError,
  });

  final ConnectionPhase connection;
  final Uri endpoint;
  final String ssid;
  final int? httpStatus;
  final bool protocolCompatible;
  final DeviceInfoPacket? deviceInfo;
  final RadarPacket? radar;
  final VitalPacket? vitals;
  final DeviceStatusPacket? deviceStatus;
  final bool radarFresh;
  final bool vitalsFresh;
  final bool statusFresh;
  final int? lastRadarValidAtMs;
  final int? lastVitalsValidAtMs;
  final int? lastStatusValidAtMs;
  final int decodeRejectCount;
  final bool monitoringActive;
  final AlarmStatus alarmStatus;
  final DetectionEvent? latestDetection;
  final List<DetectionEvent> recentDetections;
  final String? audioError;
  final String? vibrationError;
  final String? errorMessage;
  final AssessmentPhase assessmentPhase;
  final AssessmentRecord? activeAssessment;
  final AssessmentRecord? latestAssessment;
  final List<AssessmentRecord> recentAssessments;
  final double? liveHeartRateBpm;
  final int? liveSpo2Percent;
  final double? historicalHeartRateBpm;
  final int? historicalSpo2Percent;
  final DateTime? historicalMeasuredAt;
  final DateTime? lastTelemetrySuccessAt;
  final Duration? nextRetryDelay;
  final bool databaseReady;
  final int persistedDetectionCount;
  final int persistedAssessmentCount;
  final String? storageError;

  bool get isReady => connection == ConnectionPhase.ready;

  RadarPresence get presence {
    if (!isReady || !radarFresh || radar == null) {
      return RadarPresence.unavailable;
    }
    return radar!.presence;
  }

  RescueState copyWith({
    ConnectionPhase? connection,
    Uri? endpoint,
    String? ssid,
    int? httpStatus,
    bool clearHttpStatus = false,
    bool? protocolCompatible,
    DeviceInfoPacket? deviceInfo,
    bool clearDeviceInfo = false,
    RadarPacket? radar,
    bool clearRadar = false,
    VitalPacket? vitals,
    bool clearVitals = false,
    DeviceStatusPacket? deviceStatus,
    bool clearStatus = false,
    bool? radarFresh,
    bool? vitalsFresh,
    bool? statusFresh,
    int? lastRadarValidAtMs,
    bool clearLastRadar = false,
    int? lastVitalsValidAtMs,
    bool clearLastVitals = false,
    int? lastStatusValidAtMs,
    bool clearLastStatus = false,
    int? decodeRejectCount,
    bool? monitoringActive,
    AlarmStatus? alarmStatus,
    DetectionEvent? latestDetection,
    bool clearLatestDetection = false,
    List<DetectionEvent>? recentDetections,
    String? audioError,
    bool clearAudioError = false,
    String? vibrationError,
    bool clearVibrationError = false,
    String? errorMessage,
    bool clearError = false,
    AssessmentPhase? assessmentPhase,
    AssessmentRecord? activeAssessment,
    bool clearActiveAssessment = false,
    AssessmentRecord? latestAssessment,
    bool clearLatestAssessment = false,
    List<AssessmentRecord>? recentAssessments,
    double? liveHeartRateBpm,
    bool clearLiveHeartRate = false,
    int? liveSpo2Percent,
    bool clearLiveSpo2 = false,
    double? historicalHeartRateBpm,
    int? historicalSpo2Percent,
    DateTime? historicalMeasuredAt,
    bool clearHistorical = false,
    bool replaceHistorical = false,
    DateTime? lastTelemetrySuccessAt,
    bool clearLastTelemetrySuccess = false,
    Duration? nextRetryDelay,
    bool clearNextRetry = false,
    bool? databaseReady,
    int? persistedDetectionCount,
    int? persistedAssessmentCount,
    String? storageError,
    bool clearStorageError = false,
  }) {
    return RescueState(
      connection: connection ?? this.connection,
      endpoint: endpoint ?? this.endpoint,
      ssid: ssid ?? this.ssid,
      httpStatus: clearHttpStatus ? null : (httpStatus ?? this.httpStatus),
      protocolCompatible: protocolCompatible ?? this.protocolCompatible,
      deviceInfo: clearDeviceInfo ? null : (deviceInfo ?? this.deviceInfo),
      radar: clearRadar ? null : (radar ?? this.radar),
      vitals: clearVitals ? null : (vitals ?? this.vitals),
      deviceStatus: clearStatus ? null : (deviceStatus ?? this.deviceStatus),
      radarFresh: radarFresh ?? this.radarFresh,
      vitalsFresh: vitalsFresh ?? this.vitalsFresh,
      statusFresh: statusFresh ?? this.statusFresh,
      lastRadarValidAtMs: clearLastRadar
          ? null
          : (lastRadarValidAtMs ?? this.lastRadarValidAtMs),
      lastVitalsValidAtMs: clearLastVitals
          ? null
          : (lastVitalsValidAtMs ?? this.lastVitalsValidAtMs),
      lastStatusValidAtMs: clearLastStatus
          ? null
          : (lastStatusValidAtMs ?? this.lastStatusValidAtMs),
      decodeRejectCount: decodeRejectCount ?? this.decodeRejectCount,
      monitoringActive: monitoringActive ?? this.monitoringActive,
      alarmStatus: alarmStatus ?? this.alarmStatus,
      latestDetection: clearLatestDetection
          ? null
          : (latestDetection ?? this.latestDetection),
      recentDetections: recentDetections ?? this.recentDetections,
      audioError: clearAudioError ? null : (audioError ?? this.audioError),
      vibrationError: clearVibrationError
          ? null
          : (vibrationError ?? this.vibrationError),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      assessmentPhase: assessmentPhase ?? this.assessmentPhase,
      activeAssessment: clearActiveAssessment
          ? null
          : (activeAssessment ?? this.activeAssessment),
      latestAssessment: clearLatestAssessment
          ? null
          : (latestAssessment ?? this.latestAssessment),
      recentAssessments: recentAssessments ?? this.recentAssessments,
      liveHeartRateBpm: clearLiveHeartRate
          ? null
          : (liveHeartRateBpm ?? this.liveHeartRateBpm),
      liveSpo2Percent: clearLiveSpo2
          ? null
          : (liveSpo2Percent ?? this.liveSpo2Percent),
      historicalHeartRateBpm: clearHistorical
          ? null
          : (replaceHistorical
                ? historicalHeartRateBpm
                : (historicalHeartRateBpm ?? this.historicalHeartRateBpm)),
      historicalSpo2Percent: clearHistorical
          ? null
          : (replaceHistorical
                ? historicalSpo2Percent
                : (historicalSpo2Percent ?? this.historicalSpo2Percent)),
      historicalMeasuredAt: clearHistorical
          ? null
          : (replaceHistorical
                ? historicalMeasuredAt
                : (historicalMeasuredAt ?? this.historicalMeasuredAt)),
      lastTelemetrySuccessAt: clearLastTelemetrySuccess
          ? null
          : (lastTelemetrySuccessAt ?? this.lastTelemetrySuccessAt),
      nextRetryDelay: clearNextRetry
          ? null
          : (nextRetryDelay ?? this.nextRetryDelay),
      databaseReady: databaseReady ?? this.databaseReady,
      persistedDetectionCount:
          persistedDetectionCount ?? this.persistedDetectionCount,
      persistedAssessmentCount:
          persistedAssessmentCount ?? this.persistedAssessmentCount,
      storageError: clearStorageError
          ? null
          : (storageError ?? this.storageError),
    );
  }
}

final RescueState initialRescueState = RescueState(
  connection: ConnectionPhase.disconnected,
  endpoint: WifiTransport.defaultUri,
);

ConnectionPhase mapWifiPhase(WifiLinkPhase phase) {
  switch (phase) {
    case WifiLinkPhase.disconnected:
      return ConnectionPhase.disconnected;
    case WifiLinkPhase.connecting:
      return ConnectionPhase.connecting;
    case WifiLinkPhase.recovering:
      return ConnectionPhase.recovering;
    case WifiLinkPhase.ready:
      return ConnectionPhase.ready;
    case WifiLinkPhase.disconnecting:
      return ConnectionPhase.disconnecting;
    case WifiLinkPhase.error:
      return ConnectionPhase.error;
  }
}
