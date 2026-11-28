import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:resqsense/core/protocol/json_telemetry_decoder.dart';
import 'package:resqsense/data/models/sensor_packets.dart';

void main() {
  const decoder = JsonTelemetryDecoder();
  final vectors = jsonDecode(
    File('protocol/wifi_test_vectors.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('valid JSON telemetry', () {
    final result = decoder.decode(
      jsonEncode(vectors['valid_moving_and_vitals']),
    );
    expect(result, isA<JsonDecodeSuccess>());
    final document = (result as JsonDecodeSuccess).document;
    expect(document.sequence, 42);
    expect(document.radar.target, TargetState.moving);
    expect(document.radar.movingDistanceCm, 142);
    expect(document.vitals?.heartRateBpm, 72.5);
    expect(document.vitals?.spo2Percent, 98);
  });

  test('malformed JSON', () {
    final result = decoder.decode('{');
    expect(result, isA<JsonDecodeFailure>());
  });

  test('missing essential radar object', () {
    final result = decoder.decode(
      jsonEncode({
        'protocolVersion': 1,
        'sequence': 1,
        'uptimeMs': 1,
        'bootId': 'boot-a',
      }),
    );
    expect(result, isA<JsonDecodeFailure>());
  });

  test('invalid protocol version', () {
    final body = Map<String, dynamic>.from(
      vectors['valid_moving_and_vitals'] as Map,
    );
    body['protocolVersion'] = 99;
    final result = decoder.decode(jsonEncode(body));
    expect(result, isA<JsonDecodeFailure>());
  });

  test('explicitly unavailable measurements stay null', () {
    final result = decoder.decode(
      jsonEncode(vectors['valid_radar_optical_error']),
    );
    expect(result, isA<JsonDecodeSuccess>());
    final document = (result as JsonDecodeSuccess).document;
    expect(document.vitals?.heartRateBpm, isNull);
    expect(document.vitals?.spo2Percent, isNull);
    expect(document.radar.movingDistanceCm, isNull);
  });

  test('duplicate sequence is still a valid parse', () {
    final encoded = jsonEncode(vectors['valid_moving_and_vitals']);
    final first = decoder.decode(encoded);
    final second = decoder.decode(encoded);
    expect(first, isA<JsonDecodeSuccess>());
    expect(second, isA<JsonDecodeSuccess>());
    expect(
      (first as JsonDecodeSuccess).document.sequence,
      (second as JsonDecodeSuccess).document.sequence,
    );
  });

  test('healthy radar and failed optical coexist', () {
    final result = decoder.decode(
      jsonEncode(vectors['valid_radar_optical_error']),
    );
    final document = (result as JsonDecodeSuccess).document;
    expect(document.radar.health, SensorHealth.ok);
    expect(document.deviceStatus.opticalHealth, SensorHealth.error);
    expect(document.vitals?.status, MeasurementStatus.sensorError);
  });

  test('radar-only document omits vitals', () {
    final result = decoder.decode(jsonEncode(vectors['valid_radar_only']));
    final document = (result as JsonDecodeSuccess).document;
    expect(document.vitals, isNull);
    expect(document.radar.target, TargetState.noTarget);
  });
}
