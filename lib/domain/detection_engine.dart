import '../data/models/detection_event.dart';
import '../data/models/rescue_state.dart';
import '../data/models/sensor_packets.dart';

/// Pure radar-episode logic. Firmware owns the episode counter.
final class DetectionEngine {
  DetectionEngine({this.capacity = 100});

  final int capacity;
  final List<DetectionEvent> _events = [];
  final Set<String> _alertedKeys = {};
  String? _unacknowledgedId;

  List<DetectionEvent> get events => List.unmodifiable(_events);
  DetectionEvent? get latestEvent => _events.isEmpty ? null : _events.last;
  AlarmStatus get alarmStatus {
    if (_unacknowledgedId != null) {
      return AlarmStatus.unacknowledged;
    }
    if (_alertedKeys.isNotEmpty) {
      return AlarmStatus.acknowledged;
    }
    return AlarmStatus.idle;
  }

  DetectionProcessResult evaluate({
    required bool monitoringActive,
    required ConnectionPhase connection,
    required String? deviceId,
    required String? bootIdentifier,
    required bool radarFresh,
    required RadarPacket? radar,
    required bool fromLiveNotification,
    DateTime? now,
  }) {
    if (!_eligible(
      monitoringActive: monitoringActive,
      connection: connection,
      deviceId: deviceId,
      bootIdentifier: bootIdentifier,
      radarFresh: radarFresh,
      radar: radar,
      fromLiveNotification: fromLiveNotification,
    )) {
      return DetectionProcessResult(
        events: events,
        latestEvent: latestEvent,
        alarmStatus: alarmStatus,
      );
    }
    final packet = radar!;
    final key = _key(deviceId!, bootIdentifier!, packet.detectionEpisode);
    if (_alertedKeys.contains(key)) {
      return DetectionProcessResult(
        events: events,
        latestEvent: latestEvent,
        alarmStatus: alarmStatus,
      );
    }
    final event = DetectionEvent(
      id: key,
      deviceId: deviceId,
      bootIdentifier: bootIdentifier,
      episode: packet.detectionEpisode,
      observedAt: now ?? DateTime.now(),
      target: packet.target,
      movingDistanceCm: packet.movingDistanceCm,
      stationaryDistanceCm: packet.stationaryDistanceCm,
      movingEnergy: packet.movingEnergy,
      stationaryEnergy: packet.stationaryEnergy,
    );
    _alertedKeys.add(key);
    _events.add(event);
    while (_events.length > capacity) {
      _events.removeAt(0);
    }
    _unacknowledgedId = event.id;
    return DetectionProcessResult(
      newEvent: event,
      latestEvent: event,
      events: events,
      alarmStatus: AlarmStatus.unacknowledged,
    );
  }

  void acknowledge() {
    _unacknowledgedId = null;
  }

  /// Restore persisted episodes without raising an unacknowledged alarm.
  void hydrate(Iterable<DetectionEvent> events) {
    for (final event in events) {
      if (_alertedKeys.add(event.id)) {
        _events.add(event);
      }
    }
    _events.sort(
      (a, b) => a.observedAt == b.observedAt
          ? a.id.compareTo(b.id)
          : a.observedAt.compareTo(b.observedAt),
    );
    while (_events.length > capacity) {
      _events.removeAt(0);
    }
  }

  bool _eligible({
    required bool monitoringActive,
    required ConnectionPhase connection,
    required String? deviceId,
    required String? bootIdentifier,
    required bool radarFresh,
    required RadarPacket? radar,
    required bool fromLiveNotification,
  }) {
    if (!monitoringActive) {
      return false;
    }
    if (connection != ConnectionPhase.ready) {
      return false;
    }
    if (deviceId == null || deviceId.isEmpty) {
      return false;
    }
    if (bootIdentifier == null || bootIdentifier.isEmpty) {
      return false;
    }
    if (!fromLiveNotification) {
      return false;
    }
    if (!radarFresh || radar == null) {
      return false;
    }
    if (radar.health != SensorHealth.ok) {
      return false;
    }
    switch (radar.target) {
      case TargetState.moving:
      case TargetState.stationary:
      case TargetState.both:
        return true;
      case TargetState.noTarget:
      case TargetState.unknown:
        return false;
    }
  }

  String _key(String deviceId, String bootId, int episode) {
    return '$deviceId|$bootId|$episode';
  }
}
