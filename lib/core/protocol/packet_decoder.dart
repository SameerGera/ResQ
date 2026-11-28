import 'dart:typed_data';

import '../../data/models/sensor_packets.dart';
import 'protocol_constants.dart';

enum PacketDecodeErrorCode {
  invalidLength,
  invalidByteValue,
  unsupportedProtocolVersion,
  packetTypeMismatch,
  unsupportedEnumValue,
  reservedFieldNonZero,
  invalidEnergyRange,
  invalidSpo2Range,
  contradictoryValidityFlags,
  contradictoryContactStatus,
  unhealthyRadarInconsistent,
  invalidDeviceInfoHeader,
  invalidAcquisitionDuration,
  invalidMeasurementConsistency,
}

final class PacketDecodeError {
  const PacketDecodeError(this.code, this.message);

  final PacketDecodeErrorCode code;
  final String message;

  @override
  String toString() => 'PacketDecodeError($code: $message)';
}

sealed class PacketDecodeResult<T> {
  const PacketDecodeResult();
}

final class PacketDecodeSuccess<T> extends PacketDecodeResult<T> {
  const PacketDecodeSuccess(this.value);
  final T value;
}

final class PacketDecodeFailure<T> extends PacketDecodeResult<T> {
  const PacketDecodeFailure(this.error);
  final PacketDecodeError error;
}

/// Strict little-endian decoder for 20-byte ResQsense telemetry packets.
final class PacketDecoder {
  const PacketDecoder();

  PacketDecodeResult<RadarPacket> decodeRadar(List<int> bytes) {
    return _decode(bytes, PacketType.radarData, _decodeRadarBody);
  }

  PacketDecodeResult<VitalPacket> decodeVital(List<int> bytes) {
    return _decode(bytes, PacketType.vitalData, _decodeVitalBody);
  }

  PacketDecodeResult<DeviceStatusPacket> decodeDeviceStatus(List<int> bytes) {
    return _decode(bytes, PacketType.deviceStatus, _decodeDeviceStatusBody);
  }

  PacketDecodeResult<DeviceInfoPacket> decodeDeviceInfo(List<int> bytes) {
    return _decode(bytes, PacketType.deviceInfo, _decodeDeviceInfoBody);
  }

  PacketDecodeResult<Object> decodeForCharacteristic(
    BleCharacteristicKind kind,
    List<int> bytes,
  ) {
    switch (kind) {
      case BleCharacteristicKind.radar:
        return _upcast(decodeRadar(bytes));
      case BleCharacteristicKind.vital:
        return _upcast(decodeVital(bytes));
      case BleCharacteristicKind.deviceStatus:
        return _upcast(decodeDeviceStatus(bytes));
      case BleCharacteristicKind.deviceInfo:
        return _upcast(decodeDeviceInfo(bytes));
    }
  }
}

PacketDecodeResult<Object> _upcast<T>(PacketDecodeResult<T> result) {
  switch (result) {
    case PacketDecodeSuccess(:final value):
      return PacketDecodeSuccess<Object>(value as Object);
    case PacketDecodeFailure(:final error):
      return PacketDecodeFailure<Object>(error);
  }
}

PacketDecodeResult<T> _decode<T>(
  List<int> bytes,
  PacketType expectedType,
  PacketDecodeResult<T> Function(ByteData data, PacketHeader header) body,
) {
  if (bytes.length != ProtocolConstants.packetLength) {
    return PacketDecodeFailure<T>(
      PacketDecodeError(
        PacketDecodeErrorCode.invalidLength,
        'Expected ${ProtocolConstants.packetLength} bytes, got ${bytes.length}.',
      ),
    );
  }
  for (var i = 0; i < bytes.length; i++) {
    final value = bytes[i];
    if (value < 0 || value > 255) {
      return PacketDecodeFailure<T>(
        PacketDecodeError(
          PacketDecodeErrorCode.invalidByteValue,
          'Byte at offset $i is $value (required 0-255).',
        ),
      );
    }
  }

  final data = ByteData.sublistView(Uint8List.fromList(bytes));
  final version = data.getUint8(0);
  if (version != ProtocolConstants.version) {
    return PacketDecodeFailure<T>(
      PacketDecodeError(
        PacketDecodeErrorCode.unsupportedProtocolVersion,
        'Unsupported protocol version $version.',
      ),
    );
  }

  final typeValue = data.getUint8(1);
  final packetType = PacketType.fromWire(typeValue);
  if (packetType == null) {
    return PacketDecodeFailure<T>(
      PacketDecodeError(
        PacketDecodeErrorCode.unsupportedEnumValue,
        'Unsupported packet type $typeValue.',
      ),
    );
  }
  if (packetType != expectedType) {
    return PacketDecodeFailure<T>(
      PacketDecodeError(
        PacketDecodeErrorCode.packetTypeMismatch,
        'Expected $expectedType, got $packetType.',
      ),
    );
  }

  final header = PacketHeader(
    protocolVersion: version,
    packetType: packetType,
    sequenceNumber: data.getUint16(2, Endian.little),
    uptimeMs: data.getUint32(4, Endian.little),
  );

  if (expectedType == PacketType.deviceInfo &&
      (header.sequenceNumber != 0 || header.uptimeMs != 0)) {
    return PacketDecodeFailure<T>(
      const PacketDecodeError(
        PacketDecodeErrorCode.invalidDeviceInfoHeader,
        'DEVICE_INFO sequence and uptime must both be zero.',
      ),
    );
  }

  return body(data, header);
}

PacketDecodeResult<RadarPacket> _decodeRadarBody(
  ByteData data,
  PacketHeader header,
) {
  final health = SensorHealth.fromWire(data.getUint8(8));
  final target = TargetState.fromWire(data.getUint8(9));
  if (health == null || target == null) {
    return const PacketDecodeFailure(
      PacketDecodeError(
        PacketDecodeErrorCode.unsupportedEnumValue,
        'Unsupported radar health or target state.',
      ),
    );
  }

  final movingDistanceRaw = data.getUint16(10, Endian.little);
  final stationaryDistanceRaw = data.getUint16(12, Endian.little);
  final movingEnergyRaw = data.getUint8(14);
  final stationaryEnergyRaw = data.getUint8(15);
  final episode = data.getUint32(16, Endian.little);

  if (health != SensorHealth.ok) {
    final consistent =
        target == TargetState.unknown &&
        movingDistanceRaw == ProtocolConstants.distanceUnavailable &&
        stationaryDistanceRaw == ProtocolConstants.distanceUnavailable &&
        movingEnergyRaw == ProtocolConstants.energyUnavailable &&
        stationaryEnergyRaw == ProtocolConstants.energyUnavailable;
    if (!consistent) {
      return const PacketDecodeFailure(
        PacketDecodeError(
          PacketDecodeErrorCode.unhealthyRadarInconsistent,
          'Unhealthy radar must use UNKNOWN target and unavailable fields.',
        ),
      );
    }
  }

  final movingEnergy = _energy(movingEnergyRaw);
  if (movingEnergy.error != null) {
    return PacketDecodeFailure(movingEnergy.error!);
  }
  final stationaryEnergy = _energy(stationaryEnergyRaw);
  if (stationaryEnergy.error != null) {
    return PacketDecodeFailure(stationaryEnergy.error!);
  }

  return PacketDecodeSuccess(
    RadarPacket(
      header: header,
      health: health,
      target: target,
      movingDistanceCm: _distance(movingDistanceRaw),
      stationaryDistanceCm: _distance(stationaryDistanceRaw),
      movingEnergy: movingEnergy.value,
      stationaryEnergy: stationaryEnergy.value,
      detectionEpisode: episode,
      presence: _presence(health, target),
    ),
  );
}

typedef _EnergyParse = ({int? value, PacketDecodeError? error});

_EnergyParse _energy(int raw) {
  if (raw == ProtocolConstants.energyUnavailable) {
    return (value: null, error: null);
  }
  if (raw < ProtocolConstants.energyMin || raw > ProtocolConstants.energyMax) {
    return (
      value: null,
      error: PacketDecodeError(
        PacketDecodeErrorCode.invalidEnergyRange,
        'Energy $raw is outside 0-100 or 255.',
      ),
    );
  }
  return (value: raw, error: null);
}

int? _distance(int raw) {
  if (raw == ProtocolConstants.distanceUnavailable) {
    return null;
  }
  return raw;
}

RadarPresence _presence(SensorHealth health, TargetState target) {
  if (health != SensorHealth.ok || target == TargetState.unknown) {
    return RadarPresence.unavailable;
  }
  if (target == TargetState.noTarget) {
    return RadarPresence.notDetected;
  }
  return RadarPresence.detected;
}

PacketDecodeResult<VitalPacket> _decodeVitalBody(
  ByteData data,
  PacketHeader header,
) {
  final status = MeasurementStatus.fromWire(data.getUint8(8));
  final contact = OpticalContactState.fromWire(data.getUint8(9));
  if (status == null || contact == null) {
    return const PacketDecodeFailure(
      PacketDecodeError(
        PacketDecodeErrorCode.unsupportedEnumValue,
        'Unsupported measurement status or contact state.',
      ),
    );
  }
  if (!_contactMatchesStatus(status, contact)) {
    return const PacketDecodeFailure(
      PacketDecodeError(
        PacketDecodeErrorCode.contradictoryContactStatus,
        'Contact state does not match measurement status.',
      ),
    );
  }

  final heartRateRaw = data.getUint16(10, Endian.little);
  final spo2Raw = data.getUint8(12);
  final flags = data.getUint8(13);
  if ((flags & ProtocolConstants.validityReservedMask) != 0) {
    return const PacketDecodeFailure(
      PacketDecodeError(
        PacketDecodeErrorCode.reservedFieldNonZero,
        'Validity flag reserved bits must be zero.',
      ),
    );
  }

  final heartRateValid = (flags & ProtocolConstants.validityHeartRateBit) != 0;
  final spo2Valid = (flags & ProtocolConstants.validitySpo2Bit) != 0;

  if (spo2Raw != ProtocolConstants.spo2Unavailable &&
      (spo2Raw < ProtocolConstants.spo2Min ||
          spo2Raw > ProtocolConstants.spo2Max)) {
    return PacketDecodeFailure(
      PacketDecodeError(
        PacketDecodeErrorCode.invalidSpo2Range,
        'SpO2 $spo2Raw is outside 0-100 or 255.',
      ),
    );
  }

  if (status == MeasurementStatus.valid) {
    if (!heartRateValid ||
        heartRateRaw == ProtocolConstants.heartRateUnavailable ||
        heartRateRaw == 0) {
      return const PacketDecodeFailure(
        PacketDecodeError(
          PacketDecodeErrorCode.contradictoryValidityFlags,
          'VALID requires a valid non-sentinel heart rate greater than zero.',
        ),
      );
    }
    if (!spo2Valid && spo2Raw != ProtocolConstants.spo2Unavailable) {
      return const PacketDecodeFailure(
        PacketDecodeError(
          PacketDecodeErrorCode.contradictoryValidityFlags,
          'Clear SpO2 flag requires the unavailable sentinel.',
        ),
      );
    }
    if (spo2Valid && spo2Raw == ProtocolConstants.spo2Unavailable) {
      return const PacketDecodeFailure(
        PacketDecodeError(
          PacketDecodeErrorCode.contradictoryValidityFlags,
          'Set SpO2 flag requires a non-sentinel value.',
        ),
      );
    }
  } else {
    if (heartRateValid || spo2Valid) {
      return const PacketDecodeFailure(
        PacketDecodeError(
          PacketDecodeErrorCode.contradictoryValidityFlags,
          'Non-VALID packets must clear both validity flags.',
        ),
      );
    }
    if (heartRateRaw != ProtocolConstants.heartRateUnavailable ||
        spo2Raw != ProtocolConstants.spo2Unavailable) {
      return const PacketDecodeFailure(
        PacketDecodeError(
          PacketDecodeErrorCode.contradictoryValidityFlags,
          'Non-VALID packets must use unavailable measurement sentinels.',
        ),
      );
    }
  }

  if (!heartRateValid &&
      heartRateRaw != ProtocolConstants.heartRateUnavailable) {
    return const PacketDecodeFailure(
      PacketDecodeError(
        PacketDecodeErrorCode.contradictoryValidityFlags,
        'Clear heart-rate flag requires the unavailable sentinel.',
      ),
    );
  }

  final duration = data.getUint16(18, Endian.little);
  final contactConfirmed = contact == OpticalContactState.confirmed;
  if (!contactConfirmed && duration != 0) {
    return const PacketDecodeFailure(
      PacketDecodeError(
        PacketDecodeErrorCode.invalidAcquisitionDuration,
        'Acquisition duration must be zero when confirmed contact is absent.',
      ),
    );
  }

  return PacketDecodeSuccess(
    VitalPacket(
      header: header,
      status: status,
      contact: contact,
      heartRateBpm: heartRateValid ? heartRateRaw / 10.0 : null,
      spo2Percent: spo2Valid ? spo2Raw : null,
      heartRateValid: heartRateValid,
      spo2Valid: spo2Valid,
      contactEpisode: data.getUint32(14, Endian.little),
      acquisitionDurationSeconds: duration,
    ),
  );
}

bool _contactMatchesStatus(
  MeasurementStatus status,
  OpticalContactState contact,
) {
  switch (status) {
    case MeasurementStatus.noContact:
      return contact == OpticalContactState.noContact;
    case MeasurementStatus.contactCandidate:
      return contact == OpticalContactState.candidate;
    case MeasurementStatus.acquiring:
    case MeasurementStatus.valid:
    case MeasurementStatus.poorSignal:
      return contact == OpticalContactState.confirmed;
    case MeasurementStatus.sensorError:
    case MeasurementStatus.unknown:
      return contact == OpticalContactState.unknown;
  }
}

PacketDecodeResult<DeviceStatusPacket> _decodeDeviceStatusBody(
  ByteData data,
  PacketHeader header,
) {
  if (data.getUint8(18) != 0 || data.getUint8(19) != 0) {
    return const PacketDecodeFailure(
      PacketDecodeError(
        PacketDecodeErrorCode.reservedFieldNonZero,
        'DEVICE_STATUS reserved bytes must be zero.',
      ),
    );
  }
  final radarHealth = SensorHealth.fromWire(data.getUint8(16));
  final opticalHealth = SensorHealth.fromWire(data.getUint8(17));
  if (radarHealth == null || opticalHealth == null) {
    return const PacketDecodeFailure(
      PacketDecodeError(
        PacketDecodeErrorCode.unsupportedEnumValue,
        'Unsupported DEVICE_STATUS health value.',
      ),
    );
  }
  return PacketDecodeSuccess(
    DeviceStatusPacket(
      header: header,
      bootIdentifier: _bootIdentifier(data),
      radarHealth: radarHealth,
      opticalHealth: opticalHealth,
    ),
  );
}

PacketDecodeResult<DeviceInfoPacket> _decodeDeviceInfoBody(
  ByteData data,
  PacketHeader header,
) {
  if (data.getUint8(19) != 0) {
    return const PacketDecodeFailure(
      PacketDecodeError(
        PacketDecodeErrorCode.reservedFieldNonZero,
        'DEVICE_INFO reserved byte must be zero.',
      ),
    );
  }
  return PacketDecodeSuccess(
    DeviceInfoPacket(
      header: header,
      bootIdentifier: _bootIdentifier(data),
      firmwareMajor: data.getUint8(16),
      firmwareMinor: data.getUint8(17),
      firmwarePatch: data.getUint8(18),
    ),
  );
}

String _bootIdentifier(ByteData data) {
  final buffer = StringBuffer();
  for (var i = 0; i < 8; i++) {
    buffer.write(data.getUint8(8 + i).toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}
