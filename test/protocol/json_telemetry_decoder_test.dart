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

  JsonTelemetryDocument decodeRadar(Map<String, Object?> radar) {
    final body = Map<String, dynamic>.from(
      vectors['valid_moving_and_vitals'] as Map,
    );
    body['radar'] = {
      'health': 1,
      'target': 255,
      'detectionEpisode': 3,
      ...radar,
    };
    return (decoder.decode(jsonEncode(body)) as JsonDecodeSuccess).document;
  }

  test(
    'generic extension keeps absent, unknown, negative and positive distinct',
    () {
      expect(decodeRadar({}).radar?.genericPresence, isNull);
      final unknown = decodeRadar({
        'genericPresence': null,
        'genericDistanceCm': null,
      });
      expect(unknown.radar?.genericPresence, GenericRadarPresence.unknown);
      expect(unknown.radar?.presence, RadarPresence.unavailable);
      final absent = decodeRadar({
        'target': 0,
        'genericPresence': false,
        'genericDistanceCm': null,
      });
      expect(absent.radar?.genericPresence, GenericRadarPresence.absent);
      expect(absent.radar?.presence, RadarPresence.notDetected);
      // 159 cm was observed by the human on the physical radar.
      final present = decodeRadar({
        'genericPresence': true,
        'genericDistanceCm': 159,
      });
      expect(present.radar?.genericPresence, GenericRadarPresence.present);
      expect(present.radar?.genericDistanceCm, 159);
      expect(present.radar?.target, TargetState.unknown);
      expect(present.radar?.presence, RadarPresence.detected);
      expect(present.radar?.movingDistanceCm, isNull);
      expect(present.radar?.stationaryEnergy, isNull);
      expect(present.vitals?.heartRateBpm, 72.5);
    },
  );

  test(
    'rejects contradictory generic fields without rejecting valid optical data',
    () {
      for (final fields in <Map<String, Object?>>[
        {'genericPresence': true},
        {'genericDistanceCm': 42},
        {'genericPresence': 1, 'genericDistanceCm': 42},
        {'genericPresence': true, 'genericDistanceCm': 42.5},
        {'genericPresence': true, 'genericDistanceCm': 0},
        {'genericPresence': true, 'genericDistanceCm': 65535},
        {'genericPresence': true, 'genericDistanceCm': null},
        {'genericPresence': true, 'genericDistanceCm': 42, 'target': 1},
        {'genericPresence': true, 'genericDistanceCm': 42, 'movingEnergy': 0},
        {'genericPresence': true, 'genericDistanceCm': 42, 'health': 3},
        {'genericPresence': null, 'genericDistanceCm': 42},
        {'genericPresence': false, 'genericDistanceCm': 42, 'target': 0},
        {'genericPresence': false, 'genericDistanceCm': null},
        {
          'genericPresence': false,
          'genericDistanceCm': null,
          'target': 0,
          'health': 2,
        },
      ]) {
        final document = decodeRadar(fields);
        expect(document.radar, isNull, reason: '$fields');
        expect(document.hasInvalidSensor, isTrue);
        expect(document.vitals?.heartRateBpm, 72.5);
      }
    },
  );

  test('valid JSON telemetry', () {
    final result = decoder.decode(
      jsonEncode(vectors['valid_moving_and_vitals']),
    );
    expect(result, isA<JsonDecodeSuccess>());
    final document = (result as JsonDecodeSuccess).document;
    expect(document.sequence, 42);
    expect(document.radar?.target, TargetState.moving);
    expect(document.radar?.movingDistanceCm, 142);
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
    expect(document.radar?.movingDistanceCm, isNull);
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
    expect(document.radar?.health, SensorHealth.ok);
    expect(document.deviceStatus.opticalHealth, SensorHealth.error);
    expect(document.vitals?.status, MeasurementStatus.sensorError);
  });

  test('radar-only document omits vitals', () {
    final result = decoder.decode(jsonEncode(vectors['valid_radar_only']));
    final document = (result as JsonDecodeSuccess).document;
    expect(document.vitals, isNull);
    expect(document.radar?.target, TargetState.noTarget);
  });

  test('invalid sensor structure is isolated from the valid section', () {
    final body = Map<String, dynamic>.from(
      vectors['valid_moving_and_vitals'] as Map,
    );
    final radar = body['radar'];
    final optical = body['optical'];
    body['optical'] = 'invalid';
    var result = decoder.decode(jsonEncode(body)) as JsonDecodeSuccess;
    expect(result.document.radar?.presence, RadarPresence.detected);
    expect(result.document.vitals, isNull);
    expect(result.document.hasInvalidSensor, isTrue);
    body['radar'] = {'health': 99};
    body['optical'] = optical;
    result = decoder.decode(jsonEncode(body)) as JsonDecodeSuccess;
    expect(result.document.radar, isNull);
    expect(result.document.vitals?.heartRateBpm, 72.5);
    expect(result.document.hasInvalidSensor, isTrue);
    body['radar'] = radar;
    body['sequence'] = 65536;
    expect(decoder.decode(jsonEncode(body)), isA<JsonDecodeFailure>());
  });

  test('measurement bounds and sensor health gate values independently', () {
    final body = Map<String, dynamic>.from(
      vectors['valid_moving_and_vitals'] as Map,
    );
    final radar = Map<String, dynamic>.from(body['radar'] as Map);
    final optical = Map<String, dynamic>.from(body['optical'] as Map);
    radar['movingEnergy'] = 101;
    radar['movingDistanceCm'] = -1;
    optical['heartRateBpm'] = -3;
    body['radar'] = radar;
    body['optical'] = optical;
    var decoded =
        (decoder.decode(jsonEncode(body)) as JsonDecodeSuccess).document;
    expect(decoded.radar?.movingEnergy, isNull);
    expect(decoded.radar?.movingDistanceCm, isNull);
    expect(decoded.vitals?.heartRateValid, isFalse);
    expect(decoded.vitals?.spo2Percent, 98);
    optical['heartRateBpm'] = 72;
    optical['health'] = 2;
    optical['spo2Percent'] = 101;
    decoded = (decoder.decode(jsonEncode(body)) as JsonDecodeSuccess).document;
    expect(decoded.vitals?.heartRateBpm, isNull);
    expect(decoded.vitals?.spo2Percent, isNull);
    optical['health'] = 1;
    decoded = (decoder.decode(jsonEncode(body)) as JsonDecodeSuccess).document;
    expect(decoded.vitals?.heartRateBpm, 72);
    expect(decoded.vitals?.spo2Percent, isNull);
  });
}
