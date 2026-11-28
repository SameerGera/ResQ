import 'package:flutter_test/flutter_test.dart';
import 'package:resqsense/data/models/assessment_record.dart';
import 'package:resqsense/data/models/rescue_state.dart';
import 'package:resqsense/data/models/sensor_packets.dart';
import 'package:resqsense/domain/assessment_engine.dart';

VitalPacket vitals({
  OpticalContactState contact = OpticalContactState.confirmed,
  MeasurementStatus status = MeasurementStatus.valid,
  double? hr = 72.5,
  int? spo2 = 98,
  bool hrValid = true,
  bool spo2Valid = true,
  int episode = 1,
  int sequence = 1,
}) {
  return VitalPacket(
    header: PacketHeader(
      protocolVersion: 1,
      packetType: PacketType.vitalData,
      sequenceNumber: sequence,
      uptimeMs: 1000,
    ),
    status: status,
    contact: contact,
    heartRateBpm: hr,
    spo2Percent: spo2,
    heartRateValid: hrValid,
    spo2Valid: spo2Valid,
    contactEpisode: episode,
    acquisitionDurationSeconds: 8,
  );
}

AssessmentProcessResult eval(
  AssessmentEngine engine, {
  bool monitoring = true,
  ConnectionPhase connection = ConnectionPhase.ready,
  String? deviceId = 'ResQsense-01',
  String? boot = 'boot-a',
  bool fresh = true,
  VitalPacket? packet,
  bool live = true,
  String? detectionId,
  DateTime? now,
}) {
  return engine.evaluate(
    monitoringActive: monitoring,
    connection: connection,
    deviceId: deviceId,
    bootIdentifier: boot,
    vitalsFresh: fresh,
    vitals: packet,
    fromLiveNotification: live,
    unconfirmedDetectionEventId: detectionId,
    now: now,
  );
}

void main() {
  test('confirmed contact begins assessment', () {
    final engine = AssessmentEngine();
    final result = eval(
      engine,
      packet: vitals(
        status: MeasurementStatus.acquiring,
        hr: null,
        spo2: null,
        hrValid: false,
        spo2Valid: false,
      ),
    );
    expect(result.records.length, 1);
    expect(result.active, isNotNull);
    expect(result.phase, AssessmentPhase.acquiring);
  });

  test('repeated telemetry does not duplicate assessment', () {
    final engine = AssessmentEngine();
    eval(engine, packet: vitals(sequence: 1));
    final second = eval(engine, packet: vitals(sequence: 2));
    expect(second.records.length, 1);
  });

  test('acquiring transitions to valid measurement', () {
    final engine = AssessmentEngine();
    eval(
      engine,
      packet: vitals(
        status: MeasurementStatus.acquiring,
        hr: null,
        spo2: null,
        hrValid: false,
        spo2Valid: false,
      ),
    );
    final valid = eval(engine, packet: vitals(sequence: 2));
    expect(valid.phase, AssessmentPhase.validMeasurement);
    expect(valid.liveHeartRateBpm, 72.5);
    expect(valid.liveSpo2Percent, 98);
  });

  test('invalid values remain unavailable', () {
    final engine = AssessmentEngine();
    final result = eval(
      engine,
      packet: vitals(hr: null, spo2: null, hrValid: false, spo2Valid: false),
    );
    expect(result.phase, AssessmentPhase.validMeasurement);
    expect(result.liveHeartRateBpm, isNull);
    expect(result.liveSpo2Percent, isNull);
  });

  test('poor signal invalidates live readings', () {
    final engine = AssessmentEngine();
    eval(engine, packet: vitals());
    final poor = eval(
      engine,
      packet: vitals(
        status: MeasurementStatus.poorSignal,
        sequence: 2,
        hrValid: false,
        spo2Valid: false,
      ),
    );
    expect(poor.phase, AssessmentPhase.poorSignal);
    expect(poor.liveHeartRateBpm, isNull);
    expect(poor.historicalHeartRateBpm, 72.5);
  });

  test('contact removal retains historical data', () {
    final engine = AssessmentEngine();
    eval(engine, packet: vitals());
    final ended = eval(
      engine,
      packet: vitals(
        contact: OpticalContactState.noContact,
        status: MeasurementStatus.noContact,
        sequence: 2,
        hr: null,
        spo2: null,
        hrValid: false,
        spo2Valid: false,
      ),
    );
    expect(ended.phase, AssessmentPhase.contactEnded);
    expect(ended.active, isNull);
    expect(ended.historicalHeartRateBpm, 72.5);
    expect(ended.records.length, 1);
  });

  test('radar absence does not terminate assessment', () {
    final engine = AssessmentEngine();
    eval(engine, packet: vitals());
    final still = eval(engine, packet: vitals(sequence: 2));
    expect(still.active, isNotNull);
    expect(still.records.length, 1);
  });

  test('assessment without previous radar detection', () {
    final engine = AssessmentEngine();
    final result = eval(engine, packet: vitals(), detectionId: null);
    expect(result.active?.unconfirmedDetectionEventId, isNull);
    expect(result.records.length, 1);
  });

  test('stale telemetry invalidates live measurements', () {
    final engine = AssessmentEngine();
    eval(engine, packet: vitals());
    final stale = eval(engine, packet: vitals(sequence: 2), fresh: false);
    expect(stale.phase, AssessmentPhase.staleUnavailable);
    expect(stale.liveHeartRateBpm, isNull);
    expect(stale.historicalHeartRateBpm, 72.5);
  });

  test('new contact episode creates a new assessment', () {
    final engine = AssessmentEngine();
    eval(engine, packet: vitals(episode: 1));
    final next = eval(engine, packet: vitals(episode: 2, sequence: 2));
    expect(next.records.length, 2);
    expect(next.active?.contactEpisode, 2);
    expect(next.interrupted?.completion, AssessmentCompletion.interrupted);
  });

  test('no-contact after a gap does not complete an earlier episode', () {
    final engine = AssessmentEngine();
    eval(engine, packet: vitals());
    eval(engine, fresh: false);
    final result = eval(
      engine,
      packet: vitals(
        contact: OpticalContactState.noContact,
        status: MeasurementStatus.noContact,
      ),
    );
    expect(result.active, isNull);
    expect(result.latest?.completion, AssessmentCompletion.interrupted);
    expect(result.historicalHeartRateBpm, 72.5);
  });

  test(
    'cached values and a completed episode cannot restart a live assessment',
    () {
      final engine = AssessmentEngine();
      final first = eval(engine, packet: vitals());
      expect(
        eval(engine, packet: vitals(), live: false).liveHeartRateBpm,
        isNull,
      );
      eval(engine, packet: vitals());
      eval(
        engine,
        packet: vitals(
          contact: OpticalContactState.noContact,
          status: MeasurementStatus.noContact,
        ),
      );
      final repeated = eval(engine, packet: vitals());
      expect(repeated.active, isNull);
      expect(repeated.latest?.id, first.active?.id);
      expect(repeated.latest?.completion, AssessmentCompletion.completed);
      expect(repeated.liveHeartRateBpm, isNull);
    },
  );

  test('partial historical measurements describe one sample', () {
    final engine = AssessmentEngine();
    eval(engine, packet: vitals());
    final at = DateTime.utc(2026, 11, 28);
    final partial = eval(
      engine,
      packet: vitals(spo2: null, spo2Valid: false),
      now: at,
    );
    expect(partial.historicalHeartRateBpm, 72.5);
    expect(partial.historicalSpo2Percent, isNull);
    expect(partial.historicalMeasuredAt, at);
  });
}
