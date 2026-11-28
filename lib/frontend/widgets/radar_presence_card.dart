import 'package:flutter/material.dart';

import '../contracts/presentation_state.dart';
import '../theme/resqsense_theme.dart';
import '../utils/formatters.dart';
import 'status_badge.dart';

class RadarPresenceCard extends StatelessWidget {
  const RadarPresenceCard({
    super.key,
    required this.reading,
    required this.health,
    required this.freshness,
    required this.now,
    this.showDetailedMetadata = true,
  });

  final RadarReading reading;
  final SensorHealth health;
  final StreamFreshness freshness;
  final DateTime now;
  final bool showDetailedMetadata;

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;
    final bool isStale = freshness == StreamFreshness.stale;
    final bool isUnavailable =
        reading.detectionState == RadarDetectionState.unavailable ||
        health == SensorHealth.error ||
        health == SensorHealth.unavailable ||
        freshness == StreamFreshness.unavailable;

    final ({IconData icon, Color fg, Color bg, String stateWord})
    primaryVisual = _stateVisual(
      c,
      isStale: isStale,
      isUnavailable: isUnavailable,
    );

    final Color borderColor = switch (reading.detectionState) {
      RadarDetectionState.possibleTargetDetected
          when !isStale && !isUnavailable =>
        c.alarmRed,
      _ when isStale => c.warningOrange,
      _ => c.border,
    };

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: borderColor,
          width: borderColor == c.border ? 1 : 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.radar_rounded, size: 22, color: c.textPrimary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Radar presence',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                StatusBadge(
                  icon: _freshnessIcon(freshness),
                  label: ResQsenseFormatters.freshnessLabel(freshness),
                  foregroundColor: _freshnessColor(freshness, c),
                  backgroundColor: _freshnessBg(freshness, c),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              layoutBuilder: (current, previous) => isUnavailable || isStale
                  ? current ?? const SizedBox.shrink()
                  : AnimatedSwitcher.defaultLayoutBuilder(current, previous),
              child: Container(
                key: ValueKey<String>(
                  '${primaryVisual.stateWord}-$isStale-$isUnavailable',
                ),
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: primaryVisual.bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: primaryVisual.fg.withAlpha(90),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(primaryVisual.icon, size: 32, color: primaryVisual.fg),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            primaryVisual.stateWord,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: primaryVisual.fg,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _subtitleNote(isStale, isUnavailable),
                            style: TextStyle(
                              fontSize: 12,
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                StatusBadge(
                  icon: Icons.directions_walk_rounded,
                  label:
                      'Motion: ${isUnavailable ? 'Unavailable' : ResQsenseFormatters.radarMotionLabel(reading.motionState)}',
                  foregroundColor: isUnavailable
                      ? c.inactiveGrey
                      : c.textPrimary,
                  backgroundColor: c.background,
                  borderColor: c.border,
                ),
                for (final (label, distance) in [
                  ('Moving', reading.movingDistanceMeters),
                  ('Stationary', reading.stationaryDistanceMeters),
                ])
                  if (distance != null && !isUnavailable && !isStale)
                    StatusBadge(
                      icon: Icons.straighten_rounded,
                      label:
                          '$label: ${ResQsenseFormatters.formatDistance(distance)}',
                      foregroundColor: c.textPrimary,
                      backgroundColor: c.background,
                      borderColor: c.border,
                    ),
                if (isUnavailable ||
                    isStale ||
                    (reading.movingDistanceMeters == null &&
                        reading.stationaryDistanceMeters == null))
                  StatusBadge(
                    icon: Icons.straighten_rounded,
                    label: 'Distance: Unavailable',
                    foregroundColor: c.inactiveGrey,
                    backgroundColor: c.background,
                    borderColor: c.border,
                  ),
                if (showDetailedMetadata)
                  StatusBadge(
                    icon: _healthIcon(health),
                    label:
                        'Sensor health: ${ResQsenseFormatters.sensorHealthLabel(health)}',
                    foregroundColor: _healthColor(health, c),
                    backgroundColor: _healthBg(health, c),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  ResQsenseFormatters.formatUpdatedAgo(reading.timestamp, now),
                  style: ResQsenseTheme.tabularBodyStyle(
                    isStale ? c.warningOrange : c.textSecondary,
                    fontSize: 12,
                    fontWeight: isStale ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                Text(
                  ResQsenseFormatters.formatClockTime(reading.timestamp),
                  style: ResQsenseTheme.tabularBodyStyle(
                    c.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  ({IconData icon, Color fg, Color bg, String stateWord}) _stateVisual(
    ResQsenseColors c, {
    required bool isStale,
    required bool isUnavailable,
  }) {
    if (isUnavailable) {
      return (
        icon: Icons.sensors_off_rounded,
        fg: c.inactiveGrey,
        bg: c.inactiveTint,
        stateWord: 'Radar unavailable',
      );
    }
    if (isStale) {
      return (
        icon: Icons.schedule_rounded,
        fg: c.warningOrange,
        bg: c.warningTint,
        stateWord:
            '${ResQsenseFormatters.radarStateLabel(reading.detectionState)} (Stale)',
      );
    }
    switch (reading.detectionState) {
      case RadarDetectionState.possibleTargetDetected:
        return (
          icon: Icons.crisis_alert_rounded,
          fg: c.alarmRed,
          bg: c.alarmTint,
          stateWord: 'Possible target detected',
        );
      case RadarDetectionState.noTargetDetected:
        return (
          icon: Icons.sensors_rounded,
          fg: c.primaryNavy,
          bg: c.secondaryTint,
          stateWord: 'No target detected',
        );
      case RadarDetectionState.unavailable:
        return (
          icon: Icons.sensors_off_rounded,
          fg: c.inactiveGrey,
          bg: c.inactiveTint,
          stateWord: 'Radar unavailable',
        );
    }
  }

  String _subtitleNote(bool isStale, bool isUnavailable) {
    if (isUnavailable) {
      return 'Radar telemetry unavailable. Optical sensor continues independently.';
    }
    if (isStale) {
      return 'No recent radar update received within freshness window.';
    }
    switch (reading.detectionState) {
      case RadarDetectionState.possibleTargetDetected:
        return 'Possible human presence indicated. Does not confirm identity.';
      case RadarDetectionState.noTargetDetected:
        return 'No radar target reported. Does not establish absence of humans.';
      case RadarDetectionState.unavailable:
        return 'Radar telemetry unavailable.';
    }
  }

  IconData _freshnessIcon(StreamFreshness f) {
    switch (f) {
      case StreamFreshness.fresh:
        return Icons.check_circle_outline_rounded;
      case StreamFreshness.stale:
        return Icons.schedule_rounded;
      case StreamFreshness.unavailable:
        return Icons.signal_cellular_off_rounded;
    }
  }

  Color _freshnessColor(StreamFreshness f, ResQsenseColors c) {
    switch (f) {
      case StreamFreshness.fresh:
        return c.primaryNavy;
      case StreamFreshness.stale:
        return c.warningOrange;
      case StreamFreshness.unavailable:
        return c.inactiveGrey;
    }
  }

  Color _freshnessBg(StreamFreshness f, ResQsenseColors c) {
    switch (f) {
      case StreamFreshness.fresh:
        return c.secondaryTint;
      case StreamFreshness.stale:
        return c.warningTint;
      case StreamFreshness.unavailable:
        return c.inactiveTint;
    }
  }

  IconData _healthIcon(SensorHealth h) {
    switch (h) {
      case SensorHealth.healthy:
        return Icons.verified_outlined;
      case SensorHealth.degraded:
        return Icons.warning_amber_rounded;
      case SensorHealth.error:
        return Icons.error_outline_rounded;
      case SensorHealth.unavailable:
        return Icons.help_outline_rounded;
    }
  }

  Color _healthColor(SensorHealth h, ResQsenseColors c) {
    switch (h) {
      case SensorHealth.healthy:
        return c.primaryNavy;
      case SensorHealth.degraded:
        return c.warningOrange;
      case SensorHealth.error:
        return c.alarmRed;
      case SensorHealth.unavailable:
        return c.inactiveGrey;
    }
  }

  Color _healthBg(SensorHealth h, ResQsenseColors c) {
    switch (h) {
      case SensorHealth.healthy:
        return c.secondaryTint;
      case SensorHealth.degraded:
        return c.warningTint;
      case SensorHealth.error:
        return c.alarmTint;
      case SensorHealth.unavailable:
        return c.inactiveTint;
    }
  }
}
