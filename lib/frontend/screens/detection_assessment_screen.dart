import 'package:flutter/material.dart';

import '../contracts/presentation_state.dart';
import '../theme/stitch_theme.dart';
import '../utils/formatters.dart';
import '../widgets/stitch_instruments.dart';

class DetectionAssessmentScreen extends StatelessWidget {
  const DetectionAssessmentScreen({
    super.key,
    required this.state,
    required this.previousReadings,
    this.notice,
  });
  final RescueState state;
  final List<HistoryEntry> previousReadings;
  final Widget? notice;

  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);
    final status = opticalStatus(state);
    final color = opticalColor(state, c);
    final live = state.vitalReading;
    final valid =
        state.opticalStreamFreshness == StreamFreshness.fresh &&
        state.opticalContactState == OpticalContactState.validMeasurement &&
        (live.heartRateBpm != null || live.spo2Percent != null);
    final reading = state.opticalContactState == OpticalContactState.acquiring;
    final poor = state.opticalContactState == OpticalContactState.poorSignal;
    final opticalError =
        state.opticalContactState == OpticalContactState.sensorError;
    final needsGuidance = reading || poor;
    final historical = state.historicalVitals;
    final rows = [
      for (final record in previousReadings)
        (
          at: record.measuredAt ?? record.timestamp,
          hr: record.heartRateBpm,
          spo2: record.spo2Percent,
          phase: record.assessmentStage,
        ),
      if (previousReadings.isEmpty &&
          !valid &&
          (historical.heartRateBpm != null || historical.spo2Percent != null))
        (
          at: historical.timestamp,
          hr: historical.heartRateBpm,
          spo2: historical.spo2Percent,
          phase: null,
        ),
    ];
    return InstrumentPage(
      key: const PageStorageKey('assess'),
      notice: notice,
      children: [
        if (needsGuidance || opticalError)
          InstrumentNotice(
            title: poor
                ? 'Reading • Weak signal'
                : opticalError
                ? 'Optical sensor error'
                : status,
            detail: opticalError
                ? 'Check the optical sensor before taking a reading.'
                : 'Hold your fingertip steady on the sensor and shade it from bright light.',
            icon: opticalError
                ? Icons.error_outline
                : Icons.motion_photos_on_outlined,
            alert: opticalError,
          )
        else
          InstrumentLine(
            leading: Row(
              children: [
                Icon(
                  valid ? Icons.check_circle_outline : Icons.favorite_border,
                  size: 16,
                  color: color,
                ),
                const SizedBox(width: StitchSpace.sm),
                Flexible(
                  child: Text(
                    valid ? 'Finger detected • Ready' : status,
                    style: StitchType.titleMd,
                  ),
                ),
              ],
            ),
            trailing: Text(
              'MAX30100',
              style: StitchType.monoSm.copyWith(color: color),
            ),
          ),
        InstrumentPanel(
          radius: StitchSpace.panel,
          padding: const EdgeInsets.all(StitchSpace.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InstrumentMeter(
                label: 'Heart rate',
                value: valid ? live.heartRateBpm : null,
                unit: 'BPM',
                large: true,
              ),
              const SizedBox(height: StitchSpace.xl),
              Divider(height: 1, color: c.line),
              const SizedBox(height: StitchSpace.lg),
              InstrumentMeter(
                label: 'Estimated SpO₂',
                value: valid ? live.spo2Percent : null,
                unit: '%',
                large: true,
              ),
              const SizedBox(height: StitchSpace.xl),
              Divider(height: 1, color: c.line),
              const SizedBox(height: StitchSpace.md),
              InstrumentLine(
                leading: Text(
                  valid ? 'Valid measurement' : status,
                  style: StitchType.labelMd.copyWith(color: color),
                ),
                trailing: Text(
                  valid && live.timestamp != null
                      ? 'Auto • ${ResQsenseFormatters.formatClockTime(live.timestamp)}'
                      : needsGuidance
                      ? 'Reading…'
                      : 'Auto',
                  style: StitchType.monoSm.copyWith(color: c.muted),
                ),
              ),
            ],
          ),
        ),
        if (!needsGuidance)
          InstrumentDisclosure(
            key: const PageStorageKey('finger-placement'),
            title: 'How to place finger',
            child: Text(
              'Rest your fingertip lightly over the sensor. Avoid pressing hard or exposing the sensor to bright sunlight.',
              style: StitchType.body.copyWith(color: c.muted),
            ),
          ),
        if (rows.isNotEmpty) ...[
          InstrumentLine(
            leading: Text(
              'PREVIOUS READINGS',
              style: StitchType.labelMd.copyWith(color: c.muted),
            ),
            trailing: Text(
              'Not live',
              style: StitchType.labelSm.copyWith(color: c.muted),
            ),
          ),
          InstrumentPanel(
            background: c.low,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i != 0) Divider(height: 1, color: c.line),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: StitchSpace.lg,
                      vertical: StitchSpace.md,
                    ),
                    child: InstrumentLine(
                      leading: Text(
                        ResQsenseFormatters.formatClockTime(rows[i].at),
                        style: StitchType.monoSm.copyWith(color: c.muted),
                      ),
                      trailing: Text(
                        rows[i].hr != null || rows[i].spo2 != null
                            ? '${vitalValue(rows[i].hr)} BPM • ${vitalValue(rows[i].spo2)}%'
                            : rows[i].phase ?? 'No valid reading',
                        textAlign: TextAlign.end,
                        style: StitchType.monoMd.copyWith(
                          color: rows[i].phase == 'Interrupted'
                              ? c.caution
                              : c.text,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        Text(
          'Starts automatically on contact. No pulse reading does not confirm death.',
          textAlign: TextAlign.center,
          style: StitchType.labelMd.copyWith(color: c.muted),
        ),
      ],
    );
  }
}
