import 'package:flutter/foundation.dart';

import 'sensor_packets.dart';

enum AlarmStatus { idle, unacknowledged, acknowledged }

@immutable
final class DetectionEvent {
  const DetectionEvent({
    required this.id,
    required this.deviceId,
    required this.bootIdentifier,
    required this.episode,
    required this.observedAt,
    required this.target,
    required this.movingDistanceCm,
    required this.stationaryDistanceCm,
    required this.movingEnergy,
    required this.stationaryEnergy,
    this.genericPresence,
    this.genericDistanceCm,
  });

  final String id;
  final String deviceId;
  final String bootIdentifier;
  final int episode;
  final DateTime observedAt;
  final TargetState target;
  final int? movingDistanceCm;
  final int? stationaryDistanceCm;
  final int? movingEnergy;
  final int? stationaryEnergy;
  final bool? genericPresence;
  final int? genericDistanceCm;
}

@immutable
final class DetectionProcessResult {
  const DetectionProcessResult({
    required this.events,
    required this.alarmStatus,
    this.newEvent,
    this.latestEvent,
  });

  final DetectionEvent? newEvent;
  final DetectionEvent? latestEvent;
  final List<DetectionEvent> events;
  final AlarmStatus alarmStatus;

  bool get shouldStartAlarm => newEvent != null;
}
