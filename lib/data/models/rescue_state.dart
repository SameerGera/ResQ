import 'package:flutter/foundation.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

import '../../services/ble_discovery_service.dart';
import '../../services/permission_service.dart';
import 'rescue_device.dart';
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
    required this.discovery,
    this.selectedDevice,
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
    this.errorMessage,
  });

  final ConnectionPhase connection;
  final DiscoverySnapshot discovery;
  final RescueDevice? selectedDevice;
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
  final String? errorMessage;

  bool get isReady => connection == ConnectionPhase.ready;

  RescueState copyWith({
    ConnectionPhase? connection,
    DiscoverySnapshot? discovery,
    RescueDevice? selectedDevice,
    bool clearSelected = false,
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
    String? errorMessage,
    bool clearError = false,
  }) {
    return RescueState(
      connection: connection ?? this.connection,
      discovery: discovery ?? this.discovery,
      selectedDevice: clearSelected
          ? null
          : (selectedDevice ?? this.selectedDevice),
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
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

const RescueState initialRescueState = RescueState(
  connection: ConnectionPhase.disconnected,
  discovery: DiscoverySnapshot(
    phase: DiscoveryPhase.idle,
    permission: PermissionOutcome.unavailable,
    bleStatus: BleStatus.unknown,
    candidates: [],
  ),
);
