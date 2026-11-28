import 'package:flutter/material.dart';

import '../contracts/rescue_repository.dart';
import '../theme/resqsense_theme.dart';
import '../utils/formatters.dart';
import '../widgets/status_badge.dart';

class EventHistoryScreen extends StatelessWidget {
  const EventHistoryScreen({
    super.key,
    required this.events,
    required this.isLoading,
    required this.isBackendIntegrated,
    this.errorMessage,
    this.onRefresh,
  });

  final List<DetectionEvent> events;
  final bool isLoading;
  final bool isBackendIntegrated;
  final String? errorMessage;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;
    final List<DetectionEvent> sorted = List<DetectionEvent>.of(events)
      ..sort(
        (DetectionEvent a, DetectionEvent b) =>
            b.timestamp.compareTo(a.timestamp),
      );

    Widget body;
    if (isLoading && sorted.isEmpty) {
      body = const Center(child: CircularProgressIndicator());
    } else if (errorMessage != null && sorted.isEmpty) {
      body = _HistoryMessageCard(
        icon: Icons.warning_amber_rounded,
        title: 'Unable to load event history',
        detail: errorMessage!,
        onRefresh: onRefresh,
      );
    } else if (sorted.isEmpty) {
      body = _HistoryMessageCard(
        icon: Icons.history_rounded,
        title: 'No recorded detection events',
        detail: isBackendIntegrated
            ? 'Detection and assessment records persisted by the mobile backend will appear here chronologically.'
            : 'Persistent history requires CP-06 (SQLite persistence) and CP-07 repository integration. No fabricated records are displayed.',
        onRefresh: onRefresh,
      );
    } else {
      body = ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: sorted.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (BuildContext context, int index) {
          final DetectionEvent event = sorted[index];
          return Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: event.isActive ? c.alarmRed : c.border,
                width: event.isActive ? 1.5 : 1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          ResQsenseFormatters.radarStateLabel(event.radarState),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      StatusBadge(
                        icon: event.isActive
                            ? Icons.radio_button_checked_rounded
                            : Icons.inventory_2_outlined,
                        label: event.isActive ? 'Active' : 'Recorded',
                        foregroundColor:
                            event.isActive ? c.alarmRed : c.textSecondary,
                        backgroundColor:
                            event.isActive ? c.alarmTint : c.background,
                        borderColor: event.isActive ? c.alarmRed : c.border,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${ResQsenseFormatters.formatDateAndTime(event.timestamp)} • Device: ${event.deviceId}',
                    style: ResQsenseTheme.tabularBodyStyle(
                      c.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: <Widget>[
                      if (event.radarMotionState != null)
                        StatusBadge(
                          icon: Icons.directions_walk_rounded,
                          label: ResQsenseFormatters.radarMotionLabel(
                            event.radarMotionState,
                          ),
                          foregroundColor: c.textPrimary,
                          backgroundColor: c.background,
                          borderColor: c.border,
                        ),
                      if (event.radarDistanceMeters != null)
                        StatusBadge(
                          icon: Icons.straighten_rounded,
                          label: ResQsenseFormatters.formatDistance(
                            event.radarDistanceMeters,
                          ),
                          foregroundColor: c.textPrimary,
                          backgroundColor: c.background,
                          borderColor: c.border,
                        ),
                      if (event.assessmentState != null)
                        StatusBadge(
                          icon: Icons.fact_check_outlined,
                          label: ResQsenseFormatters.assessmentLabel(
                            event.assessmentState!,
                          ),
                          foregroundColor: c.primaryNavy,
                          backgroundColor: c.secondaryTint,
                        ),
                      if (event.alarmStatus != null)
                        StatusBadge(
                          icon: event.alarmStatus == AlarmStatus.acknowledged
                              ? Icons.check_circle_outline_rounded
                              : Icons.notifications_active_rounded,
                          label: event.alarmStatus == AlarmStatus.acknowledged &&
                                  event.alarmAcknowledgedAt != null
                              ? 'Acknowledged ${ResQsenseFormatters.formatClockTime(event.alarmAcknowledgedAt)}'
                              : ResQsenseFormatters.alarmLabel(
                                  event.alarmStatus!,
                                ),
                          foregroundColor:
                              event.alarmStatus == AlarmStatus.active
                                  ? c.alarmRed
                                  : c.textPrimary,
                          backgroundColor:
                              event.alarmStatus == AlarmStatus.active
                                  ? c.alarmTint
                                  : c.background,
                          borderColor: c.border,
                        ),
                    ],
                  ),
                  if (event.heartRateBpm != null ||
                      event.spo2Percent != null) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(
                      'Recorded vitals: Heart rate ${event.heartRateBpm != null ? '${event.heartRateBpm} bpm' : 'Unavailable'} • SpO₂ ${event.spo2Percent != null ? '${event.spo2Percent} %' : 'Unavailable'}',
                      style: ResQsenseTheme.tabularBodyStyle(
                        c.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    }

    if (onRefresh == null) return body;
    return RefreshIndicator(
      onRefresh: onRefresh!,
      child: body is ListView
          ? body
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: <Widget>[body],
            ),
    );
  }
}

class _HistoryMessageCard extends StatelessWidget {
  const _HistoryMessageCard({
    required this.icon,
    required this.title,
    required this.detail,
    this.onRefresh,
  });

  final IconData icon;
  final String title;
  final String detail;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icon, size: 24, color: c.textSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              detail,
              style: TextStyle(fontSize: 14, color: c.textSecondary),
            ),
            if (onRefresh != null) ...<Widget>[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => onRefresh!(),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reload History'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}