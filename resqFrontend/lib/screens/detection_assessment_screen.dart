import 'package:flutter/material.dart';

import '../contracts/rescue_repository.dart';
import '../theme/resqsense_theme.dart';
import '../utils/formatters.dart';
import '../widgets/status_badge.dart';

class DetectionAssessmentScreen extends StatelessWidget {
  const DetectionAssessmentScreen({
    super.key,
    required this.state,
    this.onAcknowledgeAlarm,
    this.isAcknowledging = false,
  });

  final RescueState state;
  final VoidCallback? onAcknowledgeAlarm;
  final bool isAcknowledging;

  static const List<String> _workflowSteps = <String>[
    'Connect',
    'Scan',
    'Detect',
    'Audible alert',
    'Rotate stick',
    'Optical contact',
    'Acquire vitals',
    'Record assessment',
    'Continue searching',
  ];

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;
    final int currentStep = _deriveWorkflowStep();

    final bool validOptics =
        state.opticalContactState == OpticalContactState.validMeasurement &&
        state.opticalStreamFreshness == StreamFreshness.fresh;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Operational sequence',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Automatic contact-based workflow. Both sensors remain independently active with no manual mode switch.',
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: List<Widget>.generate(_workflowSteps.length, (int i) {
                    final bool isCurrent = i == currentStep;
                    final bool isPast = i < currentStep;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? c.primaryNavy
                            : (isPast ? c.secondaryTint : c.background),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isCurrent ? c.primaryNavy : c.border,
                        ),
                      ),
                      child: Text(
                        '${i + 1}. ${_workflowSteps[i]}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              isCurrent ? FontWeight.w700 : FontWeight.w500,
                          color: isCurrent
                              ? Colors.white
                              : (isPast ? c.primaryNavy : c.textSecondary),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Radar detection & alarm state',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    StatusBadge(
                      icon: Icons.radar_rounded,
                      label: ResQsenseFormatters.radarStateLabel(
                        state.radarReading.detectionState,
                      ),
                      foregroundColor:
                          state.radarReading.detectionState ==
                                  RadarDetectionState.possibleTargetDetected
                              ? c.alarmRed
                              : c.textPrimary,
                      backgroundColor:
                          state.radarReading.detectionState ==
                                  RadarDetectionState.possibleTargetDetected
                              ? c.alarmTint
                              : c.background,
                      borderColor: c.border,
                    ),
                    StatusBadge(
                      icon: Icons.notifications_rounded,
                      label: ResQsenseFormatters.alarmLabel(state.alarmState),
                      foregroundColor: state.alarmState == AlarmStatus.active
                          ? c.alarmRed
                          : c.primaryNavy,
                      backgroundColor: state.alarmState == AlarmStatus.active
                          ? c.alarmTint
                          : c.secondaryTint,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _KeyValueRow(
                  label: 'Detection event timestamp',
                  value: ResQsenseFormatters.formatDateAndTime(
                    state.retainedDetectionTimestamp ??
                        state.alarmTimestamp ??
                        state.radarReading.timestamp,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Radar indicates possible presence only, not confirmed human identity. Retained detection records remain available after rotating the stick.',
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
                if (state.alarmState == AlarmStatus.active &&
                    onAcknowledgeAlarm != null) ...<Widget>[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: isAcknowledging ? null : onAcknowledgeAlarm,
                    style: FilledButton.styleFrom(
                      backgroundColor: c.alarmRed,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: Text(
                      isAcknowledging ? 'Acknowledging…' : 'Acknowledge Alarm',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Automatic optical assessment',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    StatusBadge(
                      icon: Icons.touch_app_rounded,
                      label: ResQsenseFormatters.opticalContactLabel(
                        state.opticalContactState,
                      ),
                      foregroundColor:
                          state.opticalContactState ==
                                  OpticalContactState.sensorError
                              ? c.alarmRed
                              : c.primaryNavy,
                      backgroundColor:
                          state.opticalContactState ==
                                  OpticalContactState.sensorError
                              ? c.alarmTint
                              : c.secondaryTint,
                    ),
                    StatusBadge(
                      icon: Icons.fact_check_outlined,
                      label: ResQsenseFormatters.assessmentLabel(
                        state.currentAssessmentState,
                      ),
                      foregroundColor: c.textPrimary,
                      backgroundColor: c.background,
                      borderColor: c.border,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _KeyValueRow(
                  label: 'Heart rate',
                  value: validOptics && state.vitalReading.heartRateBpm != null
                      ? '${state.vitalReading.heartRateBpm} bpm'
                      : 'Unavailable',
                ),
                const SizedBox(height: 6),
                _KeyValueRow(
                  label: 'Blood oxygen (SpO₂)',
                  value: validOptics && state.vitalReading.spo2Percent != null
                      ? '${state.vitalReading.spo2Percent} %'
                      : 'Unavailable',
                ),
                const SizedBox(height: 6),
                _KeyValueRow(
                  label: 'Last valid measurement',
                  value: ResQsenseFormatters.formatDateAndTime(
                    state.vitalReading.timestamp,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Failed pulse acquisition does not establish death. ResQsense does not perform medical diagnosis or victim identification.',
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  int _deriveWorkflowStep() {
    if (!state.isConnected) return 0;
    if (state.currentAssessmentState == AssessmentState.assessmentRecorded) {
      return 7;
    }
    if (state.opticalContactState == OpticalContactState.validMeasurement) {
      return 6;
    }
    if (state.opticalContactState == OpticalContactState.acquiring ||
        state.currentAssessmentState == AssessmentState.acquiringVitals) {
      return 5;
    }
    if (state.currentAssessmentState == AssessmentState.awaitingOpticalContact) {
      return 4;
    }
    if (state.alarmState == AlarmStatus.active) return 3;
    if (state.radarReading.detectionState ==
        RadarDetectionState.possibleTargetDetected) {
      return 2;
    }
    if (state.monitoringActive) return 1;
    return 0;
  }
}

class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(fontSize: 13, color: c.textSecondary),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: ResQsenseTheme.tabularBodyStyle(
              c.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}