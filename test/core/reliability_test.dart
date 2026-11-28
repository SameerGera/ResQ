import 'package:flutter_test/flutter_test.dart';
import 'package:resqsense/core/protocol/recovery_backoff.dart';
import 'package:resqsense/core/protocol/session_ordering.dart';
import 'package:resqsense/data/models/rescue_state.dart';
import 'package:resqsense/data/models/sensor_packets.dart';
import 'package:resqsense/domain/assessment_engine.dart';
import 'package:resqsense/domain/detection_engine.dart';

RadarPacket radar({int episode = 1, int sequence = 1}) {
  return RadarPacket(
    header: PacketHeader(
      protocolVersion: 1,
      packetType: PacketType.radarData,
      sequenceNumber: sequence,
      uptimeMs: 1,
    ),
    health: SensorHealth.ok,
    target: TargetState.moving,
    movingDistanceCm: 10,
    stationaryDistanceCm: null,
    movingEnergy: 1,
    stationaryEnergy: null,
    detectionEpisode: episode,
    presence: RadarPresence.detected,
  );
}

VitalPacket vitals({int episode = 1, int sequence = 1}) {
  return VitalPacket(
    header: PacketHeader(
      protocolVersion: 1,
      packetType: PacketType.vitalData,
      sequenceNumber: sequence,
      uptimeMs: 1,
    ),
    status: MeasurementStatus.valid,
    contact: OpticalContactState.confirmed,
    heartRateBpm: 70,
    spo2Percent: 97,
    heartRateValid: true,
    spo2Valid: true,
    contactEpisode: episode,
    acquisitionDurationSeconds: 5,
  );
}

void main() {
  test('backoff progression and reset', () {
    final backoff = RecoveryBackoff();
    expect(backoff.nextFailure().inMilliseconds, 1000);
    expect(backoff.nextFailure().inMilliseconds, 2000);
    expect(backoff.nextFailure().inMilliseconds, 4000);
    expect(backoff.nextFailure().inMilliseconds, 8000);
    expect(backoff.nextFailure().inMilliseconds, 10000);
    expect(backoff.nextFailure().inMilliseconds, 10000);
    backoff.reset();
    expect(backoff.nextFailure().inMilliseconds, 1000);
  });

  test('explicit disconnect cancels recovery acceptance', () {
    final session = SessionGeneration();
    final generation = session.begin();
    expect(session.accepts(generation), isTrue);
    session.cancel();
    expect(session.accepts(generation), isFalse);
    expect(session.isActive, isFalse);
  });

  test('stale session responses rejected', () {
    final session = SessionGeneration();
    final first = session.begin();
    final second = session.begin();
    expect(session.accepts(first), isFalse);
    expect(session.accepts(second), isTrue);
  });

  test('duplicate telemetry is not accepted as new', () {
    final ordering = SessionOrdering();
    expect(
      ordering.accept(bootId: 'a', sequence: 4),
      SequenceDecision.bootReset,
    );
    expect(
      ordering.accept(bootId: 'a', sequence: 4),
      SequenceDecision.duplicate,
    );
  });

  test('obsolete sequence is rejected', () {
    final ordering = SessionOrdering();
    ordering.accept(bootId: 'a', sequence: 10);
    expect(
      ordering.accept(bootId: 'a', sequence: 3),
      SequenceDecision.obsolete,
    );
  });

  test('confirmed reboot resets session ordering', () {
    final ordering = SessionOrdering();
    ordering.accept(bootId: 'boot-a', sequence: 40);
    expect(
      ordering.accept(bootId: 'boot-b', sequence: 1),
      SequenceDecision.bootReset,
    );
    expect(
      ordering.accept(bootId: 'boot-b', sequence: 2),
      SequenceDecision.accepted,
    );
  });

  test('uint16 wrap accepts zero and retired boots stay obsolete', () {
    final ordering = SessionOrdering();
    ordering.accept(bootId: 'boot-a', sequence: 65535);
    expect(
      ordering.accept(bootId: 'boot-a', sequence: 0),
      SequenceDecision.accepted,
    );
    expect(
      ordering.accept(bootId: 'boot-a', sequence: 65535),
      SequenceDecision.obsolete,
    );
    ordering.accept(bootId: 'boot-b', sequence: 1);
    expect(
      ordering.accept(bootId: 'boot-a', sequence: 2),
      SequenceDecision.obsolete,
    );
    expect(ordering.boot, 'boot-b');
  });

  test('recovery preserves detection deduplication', () {
    final engine = DetectionEngine();
    engine.evaluate(
      monitoringActive: true,
      connection: ConnectionPhase.ready,
      deviceId: 'ResQsense-01',
      bootIdentifier: 'boot-a',
      radarFresh: true,
      radar: radar(),
      fromLiveNotification: true,
    );
    final again = engine.evaluate(
      monitoringActive: true,
      connection: ConnectionPhase.ready,
      deviceId: 'ResQsense-01',
      bootIdentifier: 'boot-a',
      radarFresh: true,
      radar: radar(sequence: 9),
      fromLiveNotification: true,
    );
    expect(again.newEvent, isNull);
    expect(again.events.length, 1);
  });

  test('interrupted assessment preserves historical data', () {
    final engine = AssessmentEngine();
    engine.evaluate(
      monitoringActive: true,
      connection: ConnectionPhase.ready,
      deviceId: 'ResQsense-01',
      bootIdentifier: 'boot-a',
      vitalsFresh: true,
      vitals: vitals(),
      fromLiveNotification: true,
    );
    final interrupted = engine.evaluate(
      monitoringActive: true,
      connection: ConnectionPhase.recovering,
      deviceId: 'ResQsense-01',
      bootIdentifier: 'boot-a',
      vitalsFresh: false,
      vitals: vitals(sequence: 2),
      fromLiveNotification: false,
    );
    expect(interrupted.liveHeartRateBpm, isNull);
    expect(interrupted.historicalHeartRateBpm, 70);
    expect(interrupted.records.length, 1);
    expect(interrupted.active, isNotNull);
  });
}
