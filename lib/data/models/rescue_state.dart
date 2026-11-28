import 'package:flutter/foundation.dart';

import '../../core/protocol/wifi_transport.dart';
import '../../services/wifi_telemetry_service.dart';
import 'detection_event.dart';
import 'sensor_packets.dart';

enum ConnectionPhase {
  disconnected,
  connecting,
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
    case WifiLinkPhase.ready:
      return ConnectionPhase.ready;
    case WifiLinkPhase.disconnecting:
      return ConnectionPhase.disconnecting;
    case WifiLinkPhase.error:
      return ConnectionPhase.error;
  }
}
