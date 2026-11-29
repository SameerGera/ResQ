import 'package:flutter_test/flutter_test.dart';
import 'package:resqsense/data/history/history_codec.dart';
import 'package:resqsense/data/history/memory_history_store.dart';
import 'package:resqsense/data/models/assessment_record.dart';
import 'package:resqsense/data/models/detection_event.dart';
import 'package:resqsense/data/models/rescue_state.dart';
import 'package:resqsense/data/models/sensor_packets.dart';
import 'package:resqsense/data/repositories/rescue_repository.dart';
import 'package:resqsense/domain/detection_engine.dart';
import 'package:resqsense/domain/assessment_engine.dart';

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
  test(
    'generic history round-trips without reclassifying v1 unknown events',
    () {
      final legacy = HistoryCodec.detectionToRow(detection())
        ..remove('generic_presence')
        ..remove('generic_distance_cm')
        ..['target'] = TargetState.unknown.wireValue;
      final old = HistoryCodec.detectionFromRow(legacy);
      expect(old.genericPresence, isNull);
      expect(old.genericDistanceCm, isNull);
      final generic = HistoryCodec.detectionFromRow({
        ...legacy,
        'moving_distance_cm': null,
        'moving_energy': null,
        'generic_presence': 1,
        'generic_distance_cm': 41,
      });
      final row = HistoryCodec.detectionToRow(generic);
      expect(generic.id, old.id);
      expect(generic.target, TargetState.unknown);
      expect(generic.genericPresence, isTrue);
      expect(row['generic_distance_cm'], 41);
      expect(row['moving_distance_cm'], isNull);
    },
  );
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

  test('database restore failure remains isolated from link state', () async {
    final repository = RescueRepository(history: FailingHistoryStore());
    final failed = repository.state.firstWhere(
      (state) => state.storageError != null,
    );
    repository.start();
    final state = await failed;
    expect(state.databaseReady, isFalse);
    expect(state.connection, ConnectionPhase.disconnected);
    await repository.dispose();
  });

  test(
    'startup restores newest history and keeps alarm acknowledged',
    () async {
      final store = MemoryHistoryStore();
      final start = DateTime.utc(2026, 11, 28);
      for (var i = 0; i < 103; i++) {
        await store.upsertDetection(
          DetectionEvent(
            id: 'ResQsense-01|boot-a|$i',
            deviceId: 'ResQsense-01',
            bootIdentifier: 'boot-a',
            episode: i,
            observedAt: start.add(Duration(seconds: i)),
            target: TargetState.moving,
            movingDistanceCm: null,
            stationaryDistanceCm: null,
            movingEnergy: null,
            stationaryEnergy: null,
          ),
        );
      }
      final repository = RescueRepository(history: store);
      final restored = repository.state.firstWhere(
        (state) => state.databaseReady,
      );
      repository.start();
      repository.start();
      final state = await restored;
      expect(state.persistedDetectionCount, 103);
      expect(state.recentDetections.length, 100);
      expect(state.recentDetections.first.episode, 3);
      expect(state.latestDetection?.episode, 102);
      expect(state.alarmStatus, AlarmStatus.acknowledged);
      await repository.dispose();
    },
  );

  test('restored interrupted assessment is historical and serializable', () {
    final engine = AssessmentEngine()..hydrate([assessment()]);
    expect(engine.active, isNull);
    final archived = engine.latest!;
    expect(archived.completion, AssessmentCompletion.interrupted);
    final restored = HistoryCodec.assessmentFromRow(
      HistoryCodec.assessmentToRow(archived),
    );
    expect(restored.completion, AssessmentCompletion.interrupted);
    expect(restored.latestValidHeartRateBpm, 71);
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
    expect(
      HistoryCodec.shouldPersistAssessment(
        previous: first,
        current: first.copyWith(latestValidHeartRateBpm: 79),
      ),
      isTrue,
    );
  });
}
