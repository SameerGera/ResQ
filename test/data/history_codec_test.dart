import 'package:flutter_test/flutter_test.dart';
import 'package:resqsense/data/history/history_codec.dart';
import 'package:resqsense/data/history/memory_history_store.dart';
import 'package:resqsense/data/models/assessment_record.dart';
import 'package:resqsense/data/models/detection_event.dart';
import 'package:resqsense/data/models/rescue_state.dart';
import 'package:resqsense/data/models/sensor_packets.dart';
import 'package:resqsense/data/repositories/rescue_repository.dart';
import 'package:resqsense/domain/detection_engine.dart';

DetectionEvent detection({
  String id = 'ResQsense-01|boot-a|1',
  DateTime? at,
  int? distance = 12,
}) {
  return DetectionEvent(
    id: id,
    deviceId: 'ResQsense-01',
    bootIdentifier: 'boot-a',
    episode: 1,
    observedAt: at ?? DateTime.utc(2026, 1, 1, 12),
    target: TargetState.moving,
    movingDistanceCm: distance,
    stationaryDistanceCm: null,
    movingEnergy: 9,
    stationaryEnergy: null,
  );
}

AssessmentRecord assessment({
  String id = 'ResQsense-01|boot-a|3',
  AssessmentCompletion completion = AssessmentCompletion.active,
  DateTime? validAt,
}) {
  return AssessmentRecord(
    id: id,
    deviceId: 'ResQsense-01',
    bootIdentifier: 'boot-a',
    contactEpisode: 3,
    observedAt: DateTime.utc(2026, 1, 1, 13),
    contact: OpticalContactState.confirmed,
    measurement: MeasurementStatus.valid,
    phase: AssessmentPhase.validMeasurement,
    completion: completion,
    latestValidHeartRateBpm: 71,
    latestValidSpo2Percent: null,
    lastValidMeasurementAt: validAt,
  );
}

RadarPacket radar() {
  return RadarPacket(
    header: const PacketHeader(
      protocolVersion: 1,
      packetType: PacketType.radarData,
      sequenceNumber: 1,
      uptimeMs: 1,
    ),
    health: SensorHealth.ok,
    target: TargetState.moving,
    movingDistanceCm: 12,
    stationaryDistanceCm: null,
    movingEnergy: 9,
    stationaryEnergy: null,
    detectionEpisode: 1,
    presence: RadarPresence.detected,
  );
}

void main() {
  test('record serialization and null handling', () {
    final event = detection(distance: null);
    final roundTrip = HistoryCodec.detectionFromRow(
      HistoryCodec.detectionToRow(event),
    );
    expect(roundTrip.movingDistanceCm, isNull);
    expect(roundTrip.stationaryEnergy, isNull);
    final record = assessment(validAt: null);
    final restored = HistoryCodec.assessmentFromRow(
      HistoryCodec.assessmentToRow(record),
    );
    expect(restored.latestValidSpo2Percent, isNull);
    expect(restored.lastValidMeasurementAt, isNull);
    expect(restored.unconfirmedDetectionEventId, isNull);
  });

  test('stable record identity', () {
    expect(detection().id, 'ResQsense-01|boot-a|1');
    expect(assessment().id, 'ResQsense-01|boot-a|3');
  });

  test('duplicate prevention logic', () async {
    final store = MemoryHistoryStore();
    await store.open();
    final first = detection(at: DateTime.utc(2026, 1, 1));
    final second = detection(at: DateTime.utc(2026, 1, 2));
    await store.upsertDetection(first);
    await store.upsertDetection(second);
    expect(await store.detectionCount(), 1);
    expect(
      (await store.detections(limit: 10, offset: 0)).single.observedAt,
      first.observedAt,
    );
  });

  test('history ordering', () async {
    final store = MemoryHistoryStore();
    await store.open();
    await store.upsertDetection(
      detection(id: 'b', at: DateTime.utc(2026, 1, 2)),
    );
    await store.upsertDetection(
      detection(id: 'a', at: DateTime.utc(2026, 1, 1)),
    );
    final ordered = await store.detections(limit: 10, offset: 0);
    expect(ordered.map((e) => e.id).toList(), ['a', 'b']);
  });

  test('restored records not triggering alarms', () {
    final engine = DetectionEngine();
    engine.hydrate([detection()]);
    expect(engine.alarmStatus, AlarmStatus.acknowledged);
    final result = engine.evaluate(
      monitoringActive: true,
      connection: ConnectionPhase.ready,
      deviceId: 'ResQsense-01',
      bootIdentifier: 'boot-a',
      radarFresh: true,
      radar: radar(),
      fromLiveNotification: true,
    );
    expect(result.shouldStartAlarm, isFalse);
    expect(result.events.length, 1);
  });

  test('database failure preserving live monitoring', () {
    final repository = RescueRepository(history: FailingHistoryStore());
    repository.start();
    expect(repository.current.connection, ConnectionPhase.disconnected);
    expect(repository.current.monitoringActive, isFalse);
    repository.setForeground(true);
    expect(repository.current.connection, isNot(ConnectionPhase.error));
  });

  test('ordinary assessment updates are coalesced', () {
    final first = assessment(validAt: DateTime.utc(2026, 1, 1, 13));
    expect(
      HistoryCodec.shouldPersistAssessment(previous: first, current: first),
      isFalse,
    );
    expect(
      HistoryCodec.shouldPersistAssessment(
        previous: first,
        current: first.copyWith(completion: AssessmentCompletion.completed),
      ),
      isTrue,
    );
  });
}
