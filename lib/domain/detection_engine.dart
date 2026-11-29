import '../data/models/detection_event.dart';
import '../data/models/rescue_state.dart';
import '../data/models/sensor_packets.dart';

/// Pure radar-episode logic. Firmware owns the episode counter.
final class DetectionEngine {
  DetectionEngine({this.capacity = 100});

  final int capacity;
  final List<DetectionEvent> _events = [];
  final _lastEpisodeByBoot = <(String, String), int>{};
  static const _rememberedBoots = 33;
  String? _unacknowledgedId;

  List<DetectionEvent> get events => List.unmodifiable(_events);
  DetectionEvent? get latestEvent => _events.isEmpty ? null : _events.last;
  AlarmStatus get alarmStatus {
    if (_unacknowledgedId != null) {
      return AlarmStatus.unacknowledged;
    }
    if (_lastEpisodeByBoot.isNotEmpty) {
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
    final boot = (deviceId!, bootIdentifier!);
    if (!_recordEpisode(boot, packet.detectionEpisode)) {
      return DetectionProcessResult(
        events: events,
        latestEvent: latestEvent,
        alarmStatus: alarmStatus,
      );
    }
    final generic = packet.target == TargetState.unknown;
    final event = DetectionEvent(
      id: '${boot.$1}|${boot.$2}|${packet.detectionEpisode}',
      deviceId: boot.$1,
      bootIdentifier: boot.$2,
      episode: packet.detectionEpisode,
      observedAt: now ?? DateTime.now(),
      target: packet.target,
      movingDistanceCm: generic ? null : packet.movingDistanceCm,
      stationaryDistanceCm: generic ? null : packet.stationaryDistanceCm,
      movingEnergy: generic ? null : packet.movingEnergy,
      stationaryEnergy: generic ? null : packet.stationaryEnergy,
      genericPresence: generic ? true : null,
      genericDistanceCm: generic ? packet.genericDistanceCm : null,
    );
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
      _recordEpisode((event.deviceId, event.bootIdentifier), event.episode);
      if (!_events.any((existing) => existing.id == event.id)) {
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
        return false;
      case TargetState.unknown:
        final cm = radar.genericDistanceCm;
        return radar.genericPresence == GenericRadarPresence.present &&
            cm != null &&
            cm > 0 &&
            cm <= 65534;
    }
  }

  bool _recordEpisode((String, String) boot, int episode) {
    final previous = _lastEpisodeByBoot[boot];
    if (previous != null) {
      final delta = (episode - previous) % 0x100000000;
      if (delta == 0 || delta >= 0x80000000) return false;
      _lastEpisodeByBoot.remove(boot);
    }
    _lastEpisodeByBoot[boot] = episode;
    if (_lastEpisodeByBoot.length > _rememberedBoots) {
      _lastEpisodeByBoot.remove(_lastEpisodeByBoot.keys.first);
    }
    return true;
  }
}
