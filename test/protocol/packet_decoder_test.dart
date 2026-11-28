import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:resqsense/core/protocol/packet_decoder.dart';
import 'package:resqsense/data/models/sensor_packets.dart';

Map<String, dynamic> loadVectors() {
  final file = File('protocol/test_vectors.json');
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

List<int> vectorBytes(Map<String, dynamic> vector) {
  if (vector.containsKey('bytes')) {
    return (vector['bytes'] as List<dynamic>)
        .map((value) => (value as num).toInt())
        .toList();
  }
  final hex = vector['hex'] as String;
  return hex
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .map((part) => int.parse(part, radix: 16))
      .toList();
}

BleCharacteristicKind kindOf(String name) {
  switch (name) {
    case 'radar':
      return BleCharacteristicKind.radar;
    case 'vital':
      return BleCharacteristicKind.vital;
    case 'deviceStatus':
      return BleCharacteristicKind.deviceStatus;
    case 'deviceInfo':
      return BleCharacteristicKind.deviceInfo;
    default:
      throw ArgumentError('Unknown characteristic $name');
  }
}

PacketDecodeErrorCode errorOf(String name) {
  return PacketDecodeErrorCode.values.byName(name);
}

void expectHeader(PacketHeader header, Map<String, dynamic> expected) {
  expect(header.protocolVersion, expected['protocolVersion']);
  expect(header.packetType.wireValue, expected['packetType']);
  expect(header.sequenceNumber, expected['sequenceNumber']);
  expect(header.uptimeMs, expected['uptimeMs']);
}

void expectRadar(RadarPacket packet, Map<String, dynamic> expected) {
  expectHeader(packet.header, expected);
  expect(packet.health.name, expected['health']);
  expect(packet.target.name, expected['target']);
  expect(packet.movingDistanceCm, expected['movingDistanceCm']);
  expect(packet.stationaryDistanceCm, expected['stationaryDistanceCm']);
  expect(packet.movingEnergy, expected['movingEnergy']);
  expect(packet.stationaryEnergy, expected['stationaryEnergy']);
  expect(packet.detectionEpisode, expected['detectionEpisode']);
  expect(packet.presence.name, expected['presence']);
}

void expectVital(VitalPacket packet, Map<String, dynamic> expected) {
  expectHeader(packet.header, expected);
  expect(packet.status.name, expected['status']);
  expect(packet.contact.name, expected['contact']);
  expect(packet.heartRateBpm, expected['heartRateBpm']);
  expect(packet.spo2Percent, expected['spo2Percent']);
  expect(packet.heartRateValid, expected['heartRateValid']);
  expect(packet.spo2Valid, expected['spo2Valid']);
  expect(packet.contactEpisode, expected['contactEpisode']);
  expect(
    packet.acquisitionDurationSeconds,
    expected['acquisitionDurationSeconds'],
  );
}

void expectDeviceStatus(
  DeviceStatusPacket packet,
  Map<String, dynamic> expected,
) {
  expectHeader(packet.header, expected);
  expect(packet.bootIdentifier, expected['bootIdentifier']);
  expect(packet.radarHealth.name, expected['radarHealth']);
  expect(packet.opticalHealth.name, expected['opticalHealth']);
}

void expectDeviceInfo(DeviceInfoPacket packet, Map<String, dynamic> expected) {
  expectHeader(packet.header, expected);
  expect(packet.bootIdentifier, expected['bootIdentifier']);
  expect(packet.firmwareMajor, expected['firmwareMajor']);
  expect(packet.firmwareMinor, expected['firmwareMinor']);
  expect(packet.firmwarePatch, expected['firmwarePatch']);
  expect(
    packet.firmwareVersion,
    '${expected['firmwareMajor']}.${expected['firmwareMinor']}.${expected['firmwarePatch']}',
  );
}

void expectDecoded<T>(
  PacketDecodeResult<T> result,
  BleCharacteristicKind kind,
  Map<String, dynamic> expected,
) {
  expect(result, isA<PacketDecodeSuccess<T>>());
  final value = (result as PacketDecodeSuccess<T>).value;
  switch (kind) {
    case BleCharacteristicKind.radar:
      expect(value, isA<RadarPacket>());
      expectRadar(value as RadarPacket, expected);
    case BleCharacteristicKind.vital:
      expect(value, isA<VitalPacket>());
      expectVital(value as VitalPacket, expected);
    case BleCharacteristicKind.deviceStatus:
      expect(value, isA<DeviceStatusPacket>());
      expectDeviceStatus(value as DeviceStatusPacket, expected);
    case BleCharacteristicKind.deviceInfo:
      expect(value, isA<DeviceInfoPacket>());
      expectDeviceInfo(value as DeviceInfoPacket, expected);
  }
}

void main() {
  final decoder = PacketDecoder();
  final vectors = loadVectors();
  final canonical = vectors['canonical'] as Map<String, dynamic>;
  final cases = (vectors['cases'] as List<dynamic>)
      .cast<Map<String, dynamic>>();

  test('canonical radar packet', () {
    final vector = canonical['radar'] as Map<String, dynamic>;
    final result = decoder.decodeRadar(vectorBytes(vector));
    expectDecoded(
      result,
      BleCharacteristicKind.radar,
      vector['expected'] as Map<String, dynamic>,
    );
  });

  test('canonical vital packet', () {
    final vector = canonical['vital'] as Map<String, dynamic>;
    final result = decoder.decodeVital(vectorBytes(vector));
    expectDecoded(
      result,
      BleCharacteristicKind.vital,
      vector['expected'] as Map<String, dynamic>,
    );
  });

  test('canonical device status packet', () {
    final vector = canonical['deviceStatus'] as Map<String, dynamic>;
    final result = decoder.decodeDeviceStatus(vectorBytes(vector));
    expectDecoded(
      result,
      BleCharacteristicKind.deviceStatus,
      vector['expected'] as Map<String, dynamic>,
    );
  });

  test('canonical device info packet', () {
    final vector = canonical['deviceInfo'] as Map<String, dynamic>;
    final result = decoder.decodeDeviceInfo(vectorBytes(vector));
    expectDecoded(
      result,
      BleCharacteristicKind.deviceInfo,
      vector['expected'] as Map<String, dynamic>,
    );
  });

  for (final vector in cases) {
    final id = vector['id'] as String;
    final kind = kindOf(vector['characteristic'] as String);
    test(id, () {
      final result = decoder.decodeForCharacteristic(kind, vectorBytes(vector));
      if (vector.containsKey('error')) {
        expect(result, isA<PacketDecodeFailure<Object>>());
        final failure = result as PacketDecodeFailure<Object>;
        expect(failure.error.code, errorOf(vector['error'] as String));
      } else {
        expectDecoded(result, kind, vector['expected'] as Map<String, dynamic>);
      }
    });
  }
}
