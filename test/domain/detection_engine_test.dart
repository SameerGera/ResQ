import 'package:flutter_test/flutter_test.dart';
import 'package:resqsense/data/models/detection_event.dart';
import 'package:resqsense/data/models/rescue_state.dart';
import 'package:resqsense/data/models/sensor_packets.dart';
import 'package:resqsense/domain/detection_engine.dart';

RadarPacket radar({
  TargetState target = TargetState.moving,
  SensorHealth health = SensorHealth.ok,
  int episode = 1,
  int sequence = 1,
}) {
  final presence = health != SensorHealth.ok || target == TargetState.unknown
      ? RadarPresence.unavailable
      : (target == TargetState.noTarget
            ? RadarPresence.notDetected
            : RadarPresence.detected);
  return RadarPacket(
    header: PacketHeader(
      protocolVersion: 1,
      packetType: PacketType.radarData,
      sequenceNumber: sequence,
      uptimeMs: 1000,
    ),
    health: health,
    target: target,
    movingDistanceCm: 142,
    stationaryDistanceCm: null,
    movingEnergy: 84,
    stationaryEnergy: 0,
    detectionEpisode: episode,
    presence: presence,
  );
}

DetectionProcessResult eval(
  DetectionEngine engine, {
  bool monitoring = true,
  ConnectionPhase connection = ConnectionPhase.ready,
  String? deviceId = 'dev',
  String? boot = 'boot-a',
  bool fresh = true,
  RadarPacket? packet,
  bool live = true,
}) {
  return engine.evaluate(
    monitoringActive: monitoring,
    connection: connection,
    deviceId: deviceId,
    bootIdentifier: boot,
    radarFresh: fresh,
    radar: packet,
    fromLiveNotification: live,
  );
}

void main() {
  test(
    'generic presence alarms once and retains its episode through recovery',
    () {
      RadarPacket generic(
        int episode,
        int distance, {
        SensorHealth health = SensorHealth.ok,
      }) => RadarPacket(
        header: const PacketHeader(
          protocolVersion: 1,
          packetType: PacketType.radarData,
          sequenceNumber: 1,
          uptimeMs: 1000,
        ),
        health: health,
        target: TargetState.unknown,
        movingDistanceCm: null,
        stationaryDistanceCm: null,
        movingEnergy: null,
        stationaryEnergy: null,
        detectionEpisode: episode,
        presence: RadarPresence.detected,
        genericPresence: GenericRadarPresence.present,
        genericDistanceCm: distance,
      );
      final engine = DetectionEngine();
      final pending = generic(1, 159);
      expect(eval(engine, packet: pending, fresh: false).newEvent, isNull);
      expect(
        eval(
          engine,
          packet: pending,
          connection: ConnectionPhase.disconnected,
        ).newEvent,
        isNull,
      );
      final first = eval(engine, packet: pending);
      expect(first.shouldStartAlarm, isTrue);
      expect(first.newEvent?.genericPresence, isTrue);
      expect(first.newEvent?.genericDistanceCm, 159);
      expect(first.newEvent?.target, TargetState.unknown);
      expect(first.newEvent?.movingDistanceCm, isNull);
      engine.acknowledge();
      expect(engine.alarmStatus, AlarmStatus.acknowledged);
      expect(
        eval(
          engine,
          packet: generic(1, 146, health: SensorHealth.error),
        ).newEvent,
        isNull,
      );
      expect(eval(engine, packet: generic(1, 43)).shouldStartAlarm, isFalse);
      expect(
        eval(engine, packet: radar(target: TargetState.noTarget)).newEvent,
        isNull,
      );
      expect(eval(engine, packet: generic(2, 35)).shouldStartAlarm, isTrue);
    },
  );
  test('first valid positive episode generates one event', () {
    final engine = DetectionEngine();
    final result = eval(engine, packet: radar());
    expect(result.newEvent, isNotNull);
    expect(result.events.length, 1);
    expect(result.shouldStartAlarm, isTrue);
  });

  test('repeated positive packets do not duplicate events', () {
    final engine = DetectionEngine();
    eval(engine, packet: radar(sequence: 1));
    final second = eval(engine, packet: radar(sequence: 2));
    expect(second.newEvent, isNull);
    expect(second.events.length, 1);
    expect(second.shouldStartAlarm, isFalse);
  });

  test('moving to stationary in one episode is not a new event', () {
    final engine = DetectionEngine();
    eval(engine, packet: radar(target: TargetState.moving));
    final second = eval(
      engine,
      packet: radar(target: TargetState.stationary, sequence: 2),
    );
    expect(second.newEvent, isNull);
    expect(second.events.length, 1);
  });

  test('new episode generates a new event', () {
    final engine = DetectionEngine();
    eval(engine, packet: radar(episode: 1));
    final second = eval(engine, packet: radar(episode: 2, sequence: 2));
    expect(second.newEvent, isNotNull);
    expect(second.events.length, 2);
  });

  test('NO_TARGET does not generate an event', () {
    final engine = DetectionEngine();
    final result = eval(engine, packet: radar(target: TargetState.noTarget));
    expect(result.newEvent, isNull);
    expect(result.events, isEmpty);
  });

  test('stale radar telemetry does not generate an event', () {
    final engine = DetectionEngine();
    final result = eval(engine, packet: radar(), fresh: false);
    expect(result.newEvent, isNull);
    final fresh = eval(engine, packet: radar());
    expect(fresh.shouldStartAlarm, isTrue);
  });

  test('unhealthy radar does not generate an event', () {
    final engine = DetectionEngine();
    final result = eval(
      engine,
      packet: radar(health: SensorHealth.error, target: TargetState.unknown),
    );
    expect(result.newEvent, isNull);
  });

  test('disconnected state does not generate an event', () {
    final engine = DetectionEngine();
    final result = eval(
      engine,
      connection: ConnectionPhase.disconnected,
      packet: radar(),
    );
    expect(result.newEvent, isNull);
  });

  test('acknowledgement prevents replay of the same episode', () {
    final engine = DetectionEngine();
    eval(engine, packet: radar());
    engine.acknowledge();
    final second = eval(engine, packet: radar(sequence: 3));
    expect(second.newEvent, isNull);
    expect(second.shouldStartAlarm, isFalse);
  });

  test('same-boot reconnection does not duplicate an event', () {
    final engine = DetectionEngine();
    eval(engine, packet: radar());
    final reconnect = eval(
      engine,
      connection: ConnectionPhase.ready,
      packet: radar(sequence: 8),
    );
    expect(reconnect.newEvent, isNull);
    expect(reconnect.events.length, 1);
  });

  test('new boot identity is a new episode namespace', () {
    final engine = DetectionEngine();
    eval(engine, boot: 'boot-a', packet: radar());
    final second = eval(engine, boot: 'boot-b', packet: radar(sequence: 2));
    expect(second.newEvent, isNotNull);
    expect(second.events.length, 2);
  });

  test('episode-counter wraparound creates a new event', () {
    final engine = DetectionEngine();
    eval(engine, packet: radar(episode: 4294967295));
    final wrapped = eval(engine, packet: radar(episode: 0, sequence: 2));
    expect(wrapped.newEvent, isNotNull);
    expect(wrapped.events.length, 2);
    expect(wrapped.newEvent!.episode, 0);
  });

  test('previous detection history survives radar absence', () {
    final engine = DetectionEngine();
    eval(engine, packet: radar());
    final absent = eval(
      engine,
      packet: radar(target: TargetState.noTarget, sequence: 2),
    );
    expect(absent.events.length, 1);
    expect(absent.latestEvent, isNotNull);
  });

  test('history remains bounded', () {
    final engine = DetectionEngine(capacity: 3);
    for (var episode = 1; episode <= 4; episode++) {
      eval(
        engine,
        packet: radar(episode: episode, sequence: episode),
      );
    }
    expect(engine.events.length, 3);
    expect(engine.events.first.episode, 2);
    expect(engine.events.last.episode, 4);
  });

  test('older episodes cannot alert after leaving recent history', () {
    final engine = DetectionEngine(capacity: 1);
    eval(engine, packet: radar(episode: 10));
    eval(engine, packet: radar(episode: 11));
    final late = eval(engine, packet: radar(episode: 10));
    expect(late.shouldStartAlarm, isFalse);
    expect(late.events.single.episode, 11);
  });

  test('cached snapshot is not treated as a live detection', () {
    final engine = DetectionEngine();
    final result = eval(engine, packet: radar(), live: false);
    expect(result.newEvent, isNull);
  });
}
