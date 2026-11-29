import 'package:flutter/foundation.dart';

import '../../core/protocol/protocol_constants.dart';

enum PacketType {
  radarData(ProtocolConstants.packetTypeRadar),
  vitalData(ProtocolConstants.packetTypeVital),
  deviceStatus(ProtocolConstants.packetTypeDeviceStatus),
  deviceInfo(ProtocolConstants.packetTypeDeviceInfo);

  const PacketType(this.wireValue);
  final int wireValue;

  static PacketType? fromWire(int value) {
    for (final type in PacketType.values) {
      if (type.wireValue == value) {
        return type;
      }
    }
    return null;
  }
}

enum SensorHealth {
  initializing(0),
  ok(1),
  error(2),
  stale(3),
  unknown(255);

  const SensorHealth(this.wireValue);
  final int wireValue;

  static SensorHealth? fromWire(int value) {
    for (final health in SensorHealth.values) {
      if (health.wireValue == value) {
        return health;
      }
    }
    return null;
  }
}

enum TargetState {
  noTarget(0),
  moving(1),
  stationary(2),
  both(3),
  unknown(255);

  const TargetState(this.wireValue);
  final int wireValue;

  static TargetState? fromWire(int value) {
    for (final state in TargetState.values) {
      if (state.wireValue == value) {
        return state;
      }
    }
    return null;
  }
}

enum RadarPresence { detected, notDetected, unavailable }

enum GenericRadarPresence { unknown, absent, present }

enum MeasurementStatus {
  noContact(0),
  contactCandidate(1),
  acquiring(2),
  valid(3),
  poorSignal(4),
  sensorError(5),
  unknown(255);

  const MeasurementStatus(this.wireValue);
  final int wireValue;

  static MeasurementStatus? fromWire(int value) {
    for (final status in MeasurementStatus.values) {
      if (status.wireValue == value) {
        return status;
      }
    }
    return null;
  }
}

enum OpticalContactState {
  noContact(0),
  candidate(1),
  confirmed(2),
  unknown(255);

  const OpticalContactState(this.wireValue);
  final int wireValue;

  static OpticalContactState? fromWire(int value) {
    for (final state in OpticalContactState.values) {
      if (state.wireValue == value) {
        return state;
      }
    }
    return null;
  }
}

enum BleCharacteristicKind { radar, vital, deviceStatus, deviceInfo }

@immutable
final class PacketHeader {
  const PacketHeader({
    required this.protocolVersion,
    required this.packetType,
    required this.sequenceNumber,
    required this.uptimeMs,
  });

  final int protocolVersion;
  final PacketType packetType;
  final int sequenceNumber;
  final int uptimeMs;
}

@immutable
final class RadarPacket {
  const RadarPacket({
    required this.header,
    required this.health,
    required this.target,
    required this.movingDistanceCm,
    required this.stationaryDistanceCm,
    required this.movingEnergy,
    required this.stationaryEnergy,
    required this.detectionEpisode,
    required this.presence,
    this.genericPresence,
    this.genericDistanceCm,
  });

  final PacketHeader header;
  final SensorHealth health;
  final TargetState target;
  final int? movingDistanceCm;
  final int? stationaryDistanceCm;
  final int? movingEnergy;
  final int? stationaryEnergy;
  final int detectionEpisode;
  final RadarPresence presence;
  final GenericRadarPresence? genericPresence;
  final int? genericDistanceCm;
}

@immutable
final class VitalPacket {
  const VitalPacket({
    required this.header,
    required this.status,
    required this.contact,
    required this.heartRateBpm,
    required this.spo2Percent,
    required this.heartRateValid,
    required this.spo2Valid,
    required this.contactEpisode,
    required this.acquisitionDurationSeconds,
  });

  final PacketHeader header;
  final MeasurementStatus status;
  final OpticalContactState contact;
  final double? heartRateBpm;
  final int? spo2Percent;
  final bool heartRateValid;
  final bool spo2Valid;
  final int contactEpisode;
  final int acquisitionDurationSeconds;
}

@immutable
final class DeviceStatusPacket {
  const DeviceStatusPacket({
    required this.header,
    required this.bootIdentifier,
    required this.radarHealth,
    required this.opticalHealth,
  });

  final PacketHeader header;
  final String bootIdentifier;
  final SensorHealth radarHealth;
  final SensorHealth opticalHealth;
}

@immutable
final class DeviceInfoPacket {
  const DeviceInfoPacket({
    required this.header,
    required this.bootIdentifier,
    required this.firmwareMajor,
    required this.firmwareMinor,
    required this.firmwarePatch,
  });

  final PacketHeader header;
  final String bootIdentifier;
  final int? firmwareMajor;
  final int? firmwareMinor;
  final int? firmwarePatch;

  String get firmwareVersion {
    if (firmwareMajor == null ||
        firmwareMinor == null ||
        firmwarePatch == null) {
      return 'unavailable';
    }
    return '$firmwareMajor.$firmwareMinor.$firmwarePatch';
  }
}
