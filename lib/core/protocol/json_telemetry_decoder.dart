import 'dart:convert';

import '../../data/models/sensor_packets.dart';
import 'wifi_transport.dart';

final class JsonTelemetryDocument {
  const JsonTelemetryDocument({
    required this.sequence,
    required this.deviceInfo,
    required this.deviceStatus,
    required this.radar,
    this.vitals,
    this.hasInvalidSensor = false,
  });

  final int sequence;
  final DeviceInfoPacket deviceInfo;
  final DeviceStatusPacket deviceStatus;
  final RadarPacket? radar;
  final bool hasInvalidSensor;
  final VitalPacket? vitals;
}

sealed class JsonDecodeResult {
  const JsonDecodeResult();
}

final class JsonDecodeSuccess extends JsonDecodeResult {
  const JsonDecodeSuccess(this.document);
  final JsonTelemetryDocument document;
}

final class JsonDecodeFailure extends JsonDecodeResult {
  const JsonDecodeFailure(this.reason);
  final String reason;
}

/// Strict provisional JSON parser. Field names: [WifiTransport].
final class JsonTelemetryDecoder {
  const JsonTelemetryDecoder();

  JsonDecodeResult decode(String body) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      return const JsonDecodeFailure('malformed JSON');
    }
    if (decoded is! Map) {
      return const JsonDecodeFailure('root is not an object');
    }
    final map = Map<String, Object?>.from(decoded);

    final version = map[WifiTransport.kProtocolVersion];
    if (version is! int || version != WifiTransport.protocolVersion) {
      return const JsonDecodeFailure('invalid protocolVersion');
    }
    final sequence = map[WifiTransport.kSequence];
    if (sequence is! int ||
        sequence < 0 ||
        sequence > WifiTransport.maxSequence) {
      return const JsonDecodeFailure('invalid sequence');
    }
    final uptimeMs = map[WifiTransport.kUptimeMs];
    if (uptimeMs is! int || uptimeMs < 0) {
      return const JsonDecodeFailure('invalid uptimeMs');
    }
    final bootId = map[WifiTransport.kBootId];
    if (bootId is! String ||
        bootId.trim().isEmpty ||
        bootId.length > 128 ||
        _unsafeBootId.hasMatch(bootId)) {
      return const JsonDecodeFailure('invalid bootId');
    }

    final radarRaw = map[WifiTransport.kRadar];
    final opticalRaw = map[WifiTransport.kOptical];
    final radar = _radar(radarRaw, version, sequence, uptimeMs);
    final optical = _optical(opticalRaw, version, sequence, uptimeMs);
    final invalidRadar = radar == null;
    final invalidOptical = opticalRaw != null && optical == null;
    if (radar == null && optical == null) {
      return const JsonDecodeFailure('no valid sensor sections');
    }

    final infoHeader = PacketHeader(
      protocolVersion: version,
      packetType: PacketType.deviceInfo,
      sequenceNumber: sequence,
      uptimeMs: uptimeMs,
    );
    final deviceInfo = DeviceInfoPacket(
      header: infoHeader,
      bootIdentifier: bootId,
      firmwareMajor: _optInt(map[WifiTransport.kFirmwareMajor], 255),
      firmwareMinor: _optInt(map[WifiTransport.kFirmwareMinor], 255),
      firmwarePatch: _optInt(map[WifiTransport.kFirmwarePatch], 255),
    );

    final statusHeader = PacketHeader(
      protocolVersion: version,
      packetType: PacketType.deviceStatus,
      sequenceNumber: sequence,
      uptimeMs: uptimeMs,
    );
    final deviceStatus = DeviceStatusPacket(
      header: statusHeader,
      bootIdentifier: bootId,
      radarHealth: radar?.health ?? SensorHealth.unknown,
      opticalHealth: optical?.health ?? SensorHealth.unknown,
    );

    return JsonDecodeSuccess(
      JsonTelemetryDocument(
        sequence: sequence,
        deviceInfo: deviceInfo,
        deviceStatus: deviceStatus,
        radar: radar,
        vitals: optical?.packet,
        hasInvalidSensor: invalidRadar || invalidOptical,
      ),
    );
  }

  static RadarPacket? _radar(
    Object? raw,
    int version,
    int sequence,
    int uptimeMs,
  ) {
    if (raw is! Map<String, dynamic>) return null;
    final health = _health(raw[WifiTransport.kHealth]);
    final target = _target(raw[WifiTransport.kTarget]);
    final episode = _optInt(raw[WifiTransport.kDetectionEpisode], 0xffffffff);
    if (health == null || target == null || episode == null) return null;
    GenericRadarPresence? genericPresence;
    int? genericDistanceCm;
    final containsPresence = raw.containsKey(WifiTransport.kGenericPresence);
    final containsDistance = raw.containsKey(WifiTransport.kGenericDistanceCm);
    if (containsPresence != containsDistance) return null;
    if (containsPresence) {
      final presence = raw[WifiTransport.kGenericPresence];
      final distance = raw[WifiTransport.kGenericDistanceCm];
      if (presence == null) {
        if (distance != null) return null;
        genericPresence = GenericRadarPresence.unknown;
      } else {
        if (presence is! bool ||
            health != SensorHealth.ok ||
            raw[WifiTransport.kMovingDistanceCm] != null ||
            raw[WifiTransport.kStationaryDistanceCm] != null ||
            raw[WifiTransport.kMovingEnergy] != null ||
            raw[WifiTransport.kStationaryEnergy] != null) {
          return null;
        }
        if (presence) {
          final cm = _optInt(distance, 65534);
          if (target != TargetState.unknown || cm == null || cm == 0) {
            return null;
          }
          genericPresence = GenericRadarPresence.present;
          genericDistanceCm = cm;
        } else {
          if (target != TargetState.noTarget || distance != null) return null;
          genericPresence = GenericRadarPresence.absent;
        }
      }
    }
    final available =
        health == SensorHealth.ok && target != TargetState.unknown;
    return RadarPacket(
      header: PacketHeader(
        protocolVersion: version,
        packetType: PacketType.radarData,
        sequenceNumber: sequence,
        uptimeMs: uptimeMs,
      ),
      health: health,
      target: available ? target : TargetState.unknown,
      movingDistanceCm: available
          ? _optInt(raw[WifiTransport.kMovingDistanceCm], 65534)
          : null,
      stationaryDistanceCm: available
          ? _optInt(raw[WifiTransport.kStationaryDistanceCm], 65534)
          : null,
      movingEnergy: available
          ? _optInt(raw[WifiTransport.kMovingEnergy], 100)
          : null,
      stationaryEnergy: available
          ? _optInt(raw[WifiTransport.kStationaryEnergy], 100)
          : null,
      detectionEpisode: episode,
      presence: genericPresence == GenericRadarPresence.present
          ? RadarPresence.detected
          : _presence(health, target),
      genericPresence: genericPresence,
      genericDistanceCm: genericDistanceCm,
    );
  }

  static ({SensorHealth health, VitalPacket packet})? _optical(
    Object? raw,
    int version,
    int sequence,
    int uptimeMs,
  ) {
    if (raw is! Map<String, dynamic>) return null;
    final health = _health(raw[WifiTransport.kHealth]);
    final contact = _contact(raw[WifiTransport.kContact]);
    final status = _measurement(raw[WifiTransport.kStatus]);
    final episode = _optInt(raw[WifiTransport.kContactEpisode], 0xffffffff);
    final acquisition = _optInt(
      raw[WifiTransport.kAcquisitionDurationSeconds],
      65535,
    );
    if (health == null ||
        contact == null ||
        status == null ||
        episode == null ||
        acquisition == null) {
      return null;
    }
    final measuring =
        health == SensorHealth.ok &&
        contact == OpticalContactState.confirmed &&
        status == MeasurementStatus.valid;
    final rawRate = raw[WifiTransport.kHeartRateBpm];
    final hr =
        measuring &&
            rawRate is num &&
            rawRate.isFinite &&
            rawRate > 0 &&
            rawRate <= 6553.4
        ? rawRate.toDouble()
        : null;
    final spo2 = measuring
        ? _optInt(raw[WifiTransport.kSpo2Percent], 100)
        : null;
    return (
      health: health,
      packet: VitalPacket(
        header: PacketHeader(
          protocolVersion: version,
          packetType: PacketType.vitalData,
          sequenceNumber: sequence,
          uptimeMs: uptimeMs,
        ),
        contact: contact,
        status: status,
        heartRateBpm: hr,
        spo2Percent: spo2,
        heartRateValid: hr != null,
        spo2Valid: spo2 != null,
        contactEpisode: episode,
        acquisitionDurationSeconds: acquisition,
      ),
    );
  }

  static SensorHealth? _health(Object? value) {
    if (value is! int) {
      return null;
    }
    return SensorHealth.fromWire(value);
  }

  static TargetState? _target(Object? value) {
    if (value is! int) {
      return null;
    }
    return TargetState.fromWire(value);
  }

  static OpticalContactState? _contact(Object? value) {
    if (value is! int) {
      return null;
    }
    return OpticalContactState.fromWire(value);
  }

  static MeasurementStatus? _measurement(Object? value) {
    if (value is! int) {
      return null;
    }
    return MeasurementStatus.fromWire(value);
  }

  static final _unsafeBootId = RegExp(r'[\x00-\x1f\x7f]');

  static int? _optInt(Object? value, int max) =>
      value is int && value >= 0 && value <= max ? value : null;

  static RadarPresence _presence(SensorHealth health, TargetState target) {
    if (health != SensorHealth.ok || target == TargetState.unknown) {
      return RadarPresence.unavailable;
    }
    if (target == TargetState.noTarget) {
      return RadarPresence.notDetected;
    }
    return RadarPresence.detected;
  }
}
