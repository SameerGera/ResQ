import 'package:flutter/material.dart';

import '../contracts/rescue_repository.dart';
import '../theme/resqsense_theme.dart';
import '../utils/formatters.dart';
import '../widgets/optical_assessment_card.dart';
import '../widgets/radar_presence_card.dart';
import '../widgets/status_badge.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.state,
    required this.now,
    this.onStartMonitoring,
    this.onStopMonitoring,
    this.isBusy = false,
  });

  final RescueState state;
  final DateTime now;
  final VoidCallback? onStartMonitoring;
  final VoidCallback? onStopMonitoring;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;
    final bool canToggle =
        state.monitoringActive ? onStopMonitoring != null : onStartMonitoring != null;

    return Column(
      children: <Widget>[
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              _SessionOverviewStrip(state: state, now: now),
              const SizedBox(height: 16),
              RadarPresenceCard(
                reading: state.radarReading,
                health: state.radarHealth,
                freshness: state.radarStreamFreshness,
                now: now,
                showDetailedMetadata: false,
              ),
              const SizedBox(height: 16),
              OpticalAssessmentCard(
                contactState: state.opticalContactState,
                measurementStatus: state.measurementStatus,
                vitalReading: state.vitalReading,
                health: state.opticalHealth,
                freshness: state.opticalStreamFreshness,
                now: now,
                showTrendLine: false,
              ),
            ],
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border(top: BorderSide(color: c.border, width: 1)),
          ),
          child: FilledButton.icon(
            onPressed: (!canToggle || isBusy)
                ? null
                : (state.monitoringActive
                    ? onStopMonitoring
                    : onStartMonitoring),
            style: FilledButton.styleFrom(
              backgroundColor:
                  state.monitoringActive ? c.secondaryBlue : c.primaryNavy,
            ),
            icon: Icon(
              state.monitoringActive
                  ? Icons.stop_circle_outlined
                  : Icons.play_arrow_rounded,
            ),
            label: Text(
              state.monitoringActive ? 'Stop Monitoring' : 'Start Monitoring',
            ),
          ),
        ),
      ],
    );
  }
}

class _SessionOverviewStrip extends StatelessWidget {
  const _SessionOverviewStrip({
    required this.state,
    required this.now,
  });

  final RescueState state;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              StatusBadge(
                icon: state.monitoringActive
                    ? Icons.sensors_rounded
                    : Icons.pause_circle_outline_rounded,
                label: state.monitoringActive
                    ? 'Monitoring active'
                    : 'Monitoring inactive',
                foregroundColor:
                    state.monitoringActive ? c.primaryNavy : c.inactiveGrey,
                backgroundColor:
                    state.monitoringActive ? c.secondaryTint : c.inactiveTint,
              ),
              StatusBadge(
                icon: state.alarmState == AlarmStatus.active
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_none_rounded,
                label: ResQsenseFormatters.alarmLabel(state.alarmState),
                foregroundColor: state.alarmState == AlarmStatus.active
                    ? c.alarmRed
                    : c.textSecondary,
                backgroundColor: state.alarmState == AlarmStatus.active
                    ? c.alarmTint
                    : c.background,
                borderColor: c.border,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: _CompactMeta(
                  label: 'Selected device',
                  value: state.connectedDevice != null
                      ? '${state.connectedDevice!.name} (${state.connectedDevice!.id})'
                      : 'None connected',
                ),
              ),
              const SizedBox(width: 12),
              _CompactMeta(
                label: 'Last valid packet',
                value: ResQsenseFormatters.formatClockTime(
                  state.lastValidPacketTime,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompactMeta extends StatelessWidget {
  const _CompactMeta({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(fontSize: 12, color: c.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          overflow: TextOverflow.ellipsis,
          style: ResQsenseTheme.tabularBodyStyle(
            c.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}