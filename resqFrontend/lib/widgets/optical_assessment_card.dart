import 'package:flutter/material.dart';

import '../contracts/rescue_repository.dart';
import '../theme/resqsense_theme.dart';
import '../utils/formatters.dart';
import 'status_badge.dart';

class OpticalAssessmentCard extends StatelessWidget {
  const OpticalAssessmentCard({
    super.key,
    required this.contactState,
    required this.measurementStatus,
    required this.vitalReading,
    required this.health,
    required this.freshness,
    required this.now,
    this.showTrendLine = true,
  });

  final OpticalContactState contactState;
  final MeasurementStatus measurementStatus;
  final VitalReading vitalReading;
  final SensorHealth health;
  final StreamFreshness freshness;
  final DateTime now;
  final bool showTrendLine;

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;
    final bool isStale = freshness == StreamFreshness.stale;
    final bool isUnavailable =
        health == SensorHealth.unavailable ||
        freshness == StreamFreshness.unavailable;
    final bool isSensorError =
        contactState == OpticalContactState.sensorError ||
        health == SensorHealth.error ||
        measurementStatus == MeasurementStatus.error;
    final bool isPoorSignal =
        contactState == OpticalContactState.poorSignal ||
        measurementStatus == MeasurementStatus.poorSignal;
    final bool isValidTrustworthy =
        contactState == OpticalContactState.validMeasurement &&
        !isStale &&
        !isSensorError &&
        !isUnavailable;

    final int activeStepIndex = _guidedStepIndex();
    final ({IconData icon, Color fg, Color bg, String label}) stateVisual =
        _opticalVisual(c, isStale: isStale, isSensorError: isSensorError);

    final Color valueColor =
        isValidTrustworthy ? c.primaryNavy : c.inactiveGrey;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isSensorError
              ? c.alarmRed
              : (isStale || isPoorSignal ? c.warningOrange : c.border),
          width: (isSensorError || isStale || isPoorSignal) ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.monitor_heart_rounded, size: 22, color: c.textPrimary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Optical assessment',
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
            _GuidedOpticalPhaseRow(
              activeIndex: activeStepIndex,
              hasError: isSensorError,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                StatusBadge(
                  icon: stateVisual.icon,
                  label: stateVisual.label,
                  foregroundColor: stateVisual.fg,
                  backgroundColor: stateVisual.bg,
                ),
                StatusBadge(
                  icon: Icons.graphic_eq_rounded,
                  label: 'Signal quality: ${_signalQualityText(isUnavailable)}',
                  foregroundColor: _signalQualityColor(c, isUnavailable),
                  backgroundColor: _signalQualityBg(c, isUnavailable),
                ),
                StatusBadge(
                  icon: Icons.health_and_safety_outlined,
                  label:
                      'Sensor health: ${ResQsenseFormatters.sensorHealthLabel(health)}',
                  foregroundColor: _healthColor(health, c),
                  backgroundColor: _healthBg(health, c),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: Row(
                key: ValueKey<String>(
                  '${vitalReading.heartRateBpm}-${vitalReading.spo2Percent}-$isValidTrustworthy',
                ),
                children: <Widget>[
                  Expanded(
                    child: _VitalMetricBlock(
                      label: 'Heart rate',
                      valueText: isValidTrustworthy
                          ? ResQsenseFormatters.formatMetricInt(
                              vitalReading.heartRateBpm,
                            )
                          : '—',
                      unit: 'bpm',
                      valueColor: valueColor,
                      subtext: _metricStatusCaption(
                        hasValue: vitalReading.heartRateBpm != null,
                        isValidTrustworthy: isValidTrustworthy,
                        isPoorSignal: isPoorSignal,
                        isStale: isStale,
                        isSensorError: isSensorError,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _VitalMetricBlock(
                      label: 'Blood oxygen (SpO₂)',
                      valueText: isValidTrustworthy
                          ? ResQsenseFormatters.formatMetricInt(
                              vitalReading.spo2Percent,
                            )
                          : '—',
                      unit: '%',
                      valueColor: valueColor,
                      subtext: _metricStatusCaption(
                        hasValue: vitalReading.spo2Percent != null,
                        isValidTrustworthy: isValidTrustworthy,
                        isPoorSignal: isPoorSignal,
                        isStale: isStale,
                        isSensorError: isSensorError,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (showTrendLine &&
                isValidTrustworthy &&
                vitalReading.recentHeartRateSamples.length >= 2) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                'Heart rate trend (active measurement)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 44,
                width: double.infinity,
                child: CustomPaint(
                  painter: _HeartRateTrendPainter(
                    samples: vitalReading.recentHeartRateSamples,
                    lineColor: c.secondaryBlue,
                    gridColor: c.border,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'Assessment starts automatically upon tissue contact. Optical contact does not confirm victim identity.',
              style: TextStyle(fontSize: 12, color: c.textSecondary),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  'Last valid measurement:',
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
                Text(
                  ResQsenseFormatters.formatClockTime(vitalReading.timestamp),
                  style: ResQsenseTheme.tabularBodyStyle(
                    isStale ? c.warningOrange : c.textSecondary,
                    fontSize: 12,
                    fontWeight: isStale ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  int _guidedStepIndex() {
    if (contactState == OpticalContactState.validMeasurement) return 3;
    if (contactState == OpticalContactState.acquiring) {
      if (measurementStatus == MeasurementStatus.measuring) return 2;
      return 1;
    }
    if (contactState == OpticalContactState.poorSignal) return 1;
    return 0;
  }

  String _signalQualityText(bool isUnavailable) {
    if (vitalReading.signalQualityLabel != null &&
        vitalReading.signalQualityLabel!.isNotEmpty) {
      return vitalReading.signalQualityLabel!;
    }
    if (isUnavailable) return 'Unavailable';
    switch (contactState) {
      case OpticalContactState.validMeasurement:
        return 'Good';
      case OpticalContactState.poorSignal:
        return 'Poor';
      case OpticalContactState.acquiring:
        return 'Stabilizing';
      case OpticalContactState.noContact:
        return 'No contact';
      case OpticalContactState.sensorError:
        return 'Error';
    }
  }

  Color _signalQualityColor(ResQsenseColors c, bool isUnavailable) {
    if (isUnavailable) return c.inactiveGrey;
    switch (contactState) {
      case OpticalContactState.validMeasurement:
        return c.primaryNavy;
      case OpticalContactState.poorSignal:
      case OpticalContactState.acquiring:
        return c.warningOrange;
      case OpticalContactState.sensorError:
        return c.alarmRed;
      case OpticalContactState.noContact:
        return c.inactiveGrey;
    }
  }

  Color _signalQualityBg(ResQsenseColors c, bool isUnavailable) {
    if (isUnavailable) return c.inactiveTint;
    switch (contactState) {
      case OpticalContactState.validMeasurement:
        return c.secondaryTint;
      case OpticalContactState.poorSignal:
      case OpticalContactState.acquiring:
        return c.warningTint;
      case OpticalContactState.sensorError:
        return c.alarmTint;
      case OpticalContactState.noContact:
        return c.inactiveTint;
    }
  }

  ({IconData icon, Color fg, Color bg, String label}) _opticalVisual(
    ResQsenseColors c, {
    required bool isStale,
    required bool isSensorError,
  }) {
    if (isSensorError) {
      return (
        icon: Icons.error_outline_rounded,
        fg: c.alarmRed,
        bg: c.alarmTint,
        label: 'Sensor error',
      );
    }
    if (isStale) {
      return (
        icon: Icons.schedule_rounded,
        fg: c.warningOrange,
        bg: c.warningTint,
        label: '${ResQsenseFormatters.opticalContactLabel(contactState)} (Stale)',
      );
    }
    switch (contactState) {
      case OpticalContactState.validMeasurement:
        return (
          icon: Icons.check_circle_outline_rounded,
          fg: c.primaryNavy,
          bg: c.secondaryTint,
          label: 'Valid optical measurement',
        );
      case OpticalContactState.acquiring:
        return (
          icon: Icons.hourglass_top_rounded,
          fg: c.warningOrange,
          bg: c.warningTint,
          label: 'Acquiring',
        );
      case OpticalContactState.poorSignal:
        return (
          icon: Icons.signal_cellular_connected_no_internet_0_bar_rounded,
          fg: c.warningOrange,
          bg: c.warningTint,
          label: 'Poor signal',
        );
      case OpticalContactState.noContact:
        return (
          icon: Icons.touch_app_outlined,
          fg: c.inactiveGrey,
          bg: c.inactiveTint,
          label: 'No optical contact',
        );
      case OpticalContactState.sensorError:
        return (
          icon: Icons.error_outline_rounded,
          fg: c.alarmRed,
          bg: c.alarmTint,
          label: 'Sensor error',
        );
    }
  }

  String _metricStatusCaption({
    required bool hasValue,
    required bool isValidTrustworthy,
    required bool isPoorSignal,
    required bool isStale,
    required bool isSensorError,
  }) {
    if (isSensorError) return 'Sensor error';
    if (isStale) return 'Stale — withheld';
    if (isPoorSignal) return 'Poor signal — withheld';
    if (contactState == OpticalContactState.acquiring) return 'Acquiring…';
    if (contactState == OpticalContactState.noContact) return 'No contact';
    if (!isValidTrustworthy || !hasValue) return 'Unavailable';
    return 'Valid reading';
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

class _GuidedOpticalPhaseRow extends StatelessWidget {
  const _GuidedOpticalPhaseRow({
    required this.activeIndex,
    required this.hasError,
  });

  final int activeIndex;
  final bool hasError;

  static const List<String> _steps = <String>[
    'Place sensor on tissue',
    'Stabilizing',
    'Measuring',
    'Result',
  ];

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;
    return Row(
      children: List<Widget>.generate(_steps.length, (int i) {
        final bool active = !hasError && i == activeIndex;
        final bool completed = !hasError && i < activeIndex;
        final Color barColor = hasError
            ? c.alarmRed.withAlpha(110)
            : active
                ? c.primaryNavy
                : completed
                    ? c.secondaryBlue
                    : c.border;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i == _steps.length - 1 ? 0 : 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: barColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _steps[i],
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                    color: active ? c.textPrimary : c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _VitalMetricBlock extends StatelessWidget {
  const _VitalMetricBlock({
    required this.label,
    required this.valueText,
    required this.unit,
    required this.valueColor,
    required this.subtext,
  });

  final String label;
  final String valueText;
  final String unit;
  final Color valueColor;
  final String subtext;

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text(
                valueText,
                style: ResQsenseTheme.keyMeasurementStyle(valueColor),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtext,
            style: TextStyle(fontSize: 12, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _HeartRateTrendPainter extends CustomPainter {
  _HeartRateTrendPainter({
    required this.samples,
    required this.lineColor,
    required this.gridColor,
  });

  final List<int> samples;
  final Color lineColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (samples.length < 2) return;

    final Paint gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      gridPaint,
    );

    final int minVal = samples.reduce((int a, int b) => a < b ? a : b);
    final int maxVal = samples.reduce((int a, int b) => a > b ? a : b);
    final int span = (maxVal - minVal).clamp(1, 200);

    final Path path = Path();
    for (int i = 0; i < samples.length; i++) {
      final double x = (i / (samples.length - 1)) * size.width;
      final double normalized = (samples[i] - minVal) / span;
      final double y = size.height - (normalized * (size.height - 8)) - 4;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final Paint linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _HeartRateTrendPainter oldDelegate) {
    return oldDelegate.samples != samples ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.gridColor != gridColor;
  }
}