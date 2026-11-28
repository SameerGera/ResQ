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
  });

  final int sequence;
  final DeviceInfoPacket deviceInfo;
  final DeviceStatusPacket deviceStatus;
  final RadarPacket radar;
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
    if (sequence is! int || sequence < 0) {
      return const JsonDecodeFailure('invalid sequence');
    }
    final uptimeMs = map[WifiTransport.kUptimeMs];
    if (uptimeMs is! int || uptimeMs < 0) {
      return const JsonDecodeFailure('invalid uptimeMs');
    }
    final bootId = map[WifiTransport.kBootId];
    if (bootId is! String || bootId.isEmpty) {
      return const JsonDecodeFailure('invalid bootId');
    }

    final radarRaw = map[WifiTransport.kRadar];
    if (radarRaw is! Map) {
      return const JsonDecodeFailure('missing radar object');
    }
    final radarMap = Map<String, Object?>.from(radarRaw);
    final radarHealth = _health(radarMap[WifiTransport.kHealth]);
    final target = _target(radarMap[WifiTransport.kTarget]);
    final episode = radarMap[WifiTransport.kDetectionEpisode];
    if (radarHealth == null ||
        target == null ||
        episode is! int ||
        episode < 0) {
      return const JsonDecodeFailure('invalid radar essential fields');
    }

    final radarHeader = PacketHeader(
      protocolVersion: version,
      packetType: PacketType.radarData,
      sequenceNumber: sequence % 65536,
      uptimeMs: uptimeMs,
    );
    final radar = RadarPacket(
      header: radarHeader,
      health: radarHealth,
      target: target,
      movingDistanceCm: _optInt(radarMap[WifiTransport.kMovingDistanceCm]),
      stationaryDistanceCm: _optInt(
        radarMap[WifiTransport.kStationaryDistanceCm],
      ),
      movingEnergy: _optInt(radarMap[WifiTransport.kMovingEnergy]),
      stationaryEnergy: _optInt(radarMap[WifiTransport.kStationaryEnergy]),
      detectionEpisode: episode,
      presence: _presence(radarHealth, target),
    );

    VitalPacket? vitals;
    SensorHealth opticalHealth = SensorHealth.unknown;
    final opticalRaw = map[WifiTransport.kOptical];
    if (opticalRaw != null) {
      if (opticalRaw is! Map) {
        return const JsonDecodeFailure('optical is not an object');
      }
      final opticalMap = Map<String, Object?>.from(opticalRaw);
      final parsedHealth = _health(opticalMap[WifiTransport.kHealth]);
      final contact = _contact(opticalMap[WifiTransport.kContact]);
      final status = _measurement(opticalMap[WifiTransport.kStatus]);
      final contactEpisode = opticalMap[WifiTransport.kContactEpisode];
      final acquisition = opticalMap[WifiTransport.kAcquisitionDurationSeconds];
      if (parsedHealth == null ||
          contact == null ||
          status == null ||
          contactEpisode is! int ||
          contactEpisode < 0 ||
          acquisition is! int ||
          acquisition < 0) {
        return const JsonDecodeFailure('invalid optical essential fields');
      }
      opticalHealth = parsedHealth;
      final hr = _optNum(opticalMap[WifiTransport.kHeartRateBpm]);
      final spo2 = _optInt(opticalMap[WifiTransport.kSpo2Percent]);
      vitals = VitalPacket(
        header: PacketHeader(
          protocolVersion: version,
          packetType: PacketType.vitalData,
          sequenceNumber: sequence % 65536,
          uptimeMs: uptimeMs,
        ),
        status: status,
        contact: contact,
        heartRateBpm: hr,
        spo2Percent: spo2,
        heartRateValid: hr != null,
        spo2Valid: spo2 != null,
        contactEpisode: contactEpisode,
        acquisitionDurationSeconds: acquisition,
      );
    }

    final infoHeader = PacketHeader(
      protocolVersion: version,
      packetType: PacketType.deviceInfo,
      sequenceNumber: sequence % 65536,
      uptimeMs: uptimeMs,
    );
    final deviceInfo = DeviceInfoPacket(
      header: infoHeader,
      bootIdentifier: bootId,
      firmwareMajor: _optInt(map[WifiTransport.kFirmwareMajor]),
      firmwareMinor: _optInt(map[WifiTransport.kFirmwareMinor]),
      firmwarePatch: _optInt(map[WifiTransport.kFirmwarePatch]),
    );

    final statusHeader = PacketHeader(
      protocolVersion: version,
      packetType: PacketType.deviceStatus,
      sequenceNumber: sequence % 65536,
      uptimeMs: uptimeMs,
    );
    final deviceStatus = DeviceStatusPacket(
      header: statusHeader,
      bootIdentifier: bootId,
      radarHealth: radarHealth,
      opticalHealth: opticalHealth,
    );

    return JsonDecodeSuccess(
      JsonTelemetryDocument(
        sequence: sequence,
        deviceInfo: deviceInfo,
        deviceStatus: deviceStatus,
        radar: radar,
        vitals: vitals,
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

  static int? _optInt(Object? value) {
    if (value == null) {
      return null;
    }
    if (value is int) {
      return value;
    }
    return null;
  }

  static double? _optNum(Object? value) {
    if (value == null) {
      return null;
    }
    if (value is int) {
      return value.toDouble();
    }
    if (value is double) {
      return value;
    }
    return null;
  }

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
