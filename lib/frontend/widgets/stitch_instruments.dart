import 'package:flutter/material.dart';

import '../contracts/presentation_state.dart';
import '../theme/stitch_theme.dart';
import '../utils/formatters.dart';

class InstrumentPage extends StatelessWidget {
  const InstrumentPage({super.key, required this.children, this.notice});
  final List<Widget> children;
  final Widget? notice;

  @override
  Widget build(BuildContext context) {
    final content = [if (notice != null) notice!, ...children];
    return ListView(
      primary: false,
      padding: const EdgeInsets.symmetric(
        horizontal: StitchSpace.page,
        vertical: StitchSpace.lg,
      ),
      children: [
        for (var i = 0; i < content.length; i++) ...[
          if (i != 0) const SizedBox(height: StitchSpace.lg),
          content[i],
        ],
      ],
    );
  }
}

class InstrumentPanel extends StatelessWidget {
  const InstrumentPanel({
    super.key,
    required this.child,
    this.background,
    this.border,
    this.padding = const EdgeInsets.all(StitchSpace.lg),
    this.radius = StitchSpace.largeRadius,
  });
  final Widget child;
  final Color? background, border;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: background ?? c.panel,
        border: Border.all(color: border ?? c.line),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: child,
    );
  }
}

enum InstrumentActionKind { primary, secondary, alert }

class InstrumentAction extends StatelessWidget {
  const InstrumentAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = InstrumentActionKind.primary,
    this.fullWidth = true,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final InstrumentActionKind kind;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);
    final (background, foreground) = switch (kind) {
      InstrumentActionKind.primary => (c.primary, c.onPrimary),
      InstrumentActionKind.secondary => (c.high, c.text),
      InstrumentActionKind.alert => (c.error, c.onError),
    };
    return SizedBox(
      width: fullWidth ? double.infinity : null,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: foreground,
          backgroundColor: background,
          disabledForegroundColor: c.muted,
          disabledBackgroundColor: c.high,
          minimumSize: const Size(StitchSpace.touch, StitchSpace.touch),
          padding: const EdgeInsets.symmetric(
            horizontal: StitchSpace.xl,
            vertical: StitchSpace.md,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(StitchSpace.largeRadius),
            side: kind == InstrumentActionKind.secondary
                ? BorderSide(color: c.line)
                : BorderSide.none,
          ),
          textStyle: StitchType.label,
          animationDuration: instrumentMotion(context),
        ),
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: StitchSpace.sm,
          runSpacing: StitchSpace.xs,
          children: [
            if (icon != null) Icon(icon, size: 18),
            Text(label, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class InstrumentLine extends StatelessWidget {
  const InstrumentLine({
    super.key,
    required this.leading,
    required this.trailing,
  });
  final Widget leading;
  final Widget trailing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (MediaQuery.textScalerOf(context).scale(14) > 21 ||
          constraints.maxWidth < 236) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            leading,
            const SizedBox(height: StitchSpace.xs),
            trailing,
          ],
        );
      }
      return Row(
        children: [
          Expanded(child: leading),
          const SizedBox(width: StitchSpace.sm),
          Flexible(
            child: Align(alignment: Alignment.centerRight, child: trailing),
          ),
        ],
      );
    },
  );
}

class InstrumentDisclosure extends StatelessWidget {
  const InstrumentDisclosure({
    super.key,
    required this.title,
    required this.child,
    this.initiallyExpanded = false,
  });
  final String title;
  final Widget child;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(StitchSpace.largeRadius),
      side: BorderSide(color: c.line),
    );
    return ExpansionTile(
      initiallyExpanded: initiallyExpanded,
      expansionAnimationStyle: AnimationStyle(
        duration: instrumentMotion(context),
        curve: Curves.easeOut,
      ),
      collapsedShape: shape,
      shape: shape,
      collapsedBackgroundColor: c.low,
      backgroundColor: c.low,
      minTileHeight: StitchSpace.touch,
      tilePadding: const EdgeInsets.symmetric(
        horizontal: StitchSpace.lg,
        vertical: StitchSpace.md,
      ),
      childrenPadding: const EdgeInsets.fromLTRB(
        StitchSpace.lg,
        0,
        StitchSpace.lg,
        StitchSpace.lg,
      ),
      title: Text(title, style: StitchType.label.copyWith(color: c.text)),
      children: [child],
    );
  }
}

Duration instrumentMotion(BuildContext context, [int milliseconds = 150]) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

class InstrumentNotice extends StatelessWidget {
  const InstrumentNotice({
    super.key,
    required this.title,
    required this.detail,
    required this.icon,
    this.alert = false,
    this.action,
  });
  final String title, detail;
  final IconData icon;
  final bool alert;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);
    final accent = alert ? c.error : c.caution;
    final text = alert ? c.onErrorPanel : c.onCaution;
    final panel = InstrumentPanel(
      background: alert ? c.errorPanel : c.cautionPanel,
      border: accent,
      radius: alert ? StitchSpace.panel : StitchSpace.largeRadius,
      padding: EdgeInsets.all(alert ? StitchSpace.lg : StitchSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: alert ? 22 : 18, color: accent),
                const SizedBox(width: StitchSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: (alert ? StitchType.title : StitchType.titleMd)
                            .copyWith(color: text),
                      ),
                      if (detail.isNotEmpty) ...[
                        const SizedBox(height: StitchSpace.xs),
                        Text(
                          detail,
                          style: (alert ? StitchType.monoMd : StitchType.body)
                              .copyWith(color: text),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: StitchSpace.md),
            action!,
          ],
        ],
      ),
    );
    if (!alert || MediaQuery.disableAnimationsOf(context)) return panel;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.72, end: 1.0),
      curve: const Cubic(0.2, 0, 0, 1),
      duration: const Duration(milliseconds: 220),
      builder: (_, opacity, child) => Opacity(opacity: opacity, child: child),
      child: panel,
    );
  }
}

class ProbeNotice extends StatelessWidget {
  const ProbeNotice({
    super.key,
    required this.state,
    required this.onAcknowledge,
    required this.isAcknowledging,
    required this.includeStorage,
  });
  final RescueState state;
  final VoidCallback onAcknowledge;
  final bool isAcknowledging;
  final bool includeStorage;

  @override
  Widget build(BuildContext context) {
    final alarm = state.alarmState == AlarmStatus.active;
    final errors = state.errors.entries
        .where((entry) => includeStorage || entry.key != 'Storage')
        .toList();
    final recovering = state.connectionState == ConnectionStatus.reconnecting;
    final radar = state.radarReading;
    final currentPresence =
        radar.detectionState == RadarDetectionState.possibleTargetDetected;
    final distance =
        radar.movingDistanceMeters ?? radar.stationaryDistanceMeters;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (alarm)
          InstrumentNotice(
            title: 'Possible presence detected',
            detail: currentPresence
                ? [
                    if (radar.motionState != null)
                      ResQsenseFormatters.radarMotionLabel(radar.motionState),
                    if (distance != null) distanceCm(distance),
                  ].join(' • ')
                : 'Alert at ${ResQsenseFormatters.formatClockTime(state.alarmTimestamp)}',
            alert: true,
            icon: Icons.warning_amber_rounded,
            action: InstrumentAction(
              label: isAcknowledging ? 'Marking seen…' : 'Mark Seen',
              icon: Icons.check_circle_outline,
              kind: InstrumentActionKind.alert,
              onPressed: isAcknowledging ? null : onAcknowledge,
            ),
          ),
        if (alarm && (recovering || errors.isNotEmpty))
          const SizedBox(height: StitchSpace.sm),
        if (recovering || errors.isNotEmpty)
          InstrumentNotice(
            title: recovering
                ? 'Recovering telemetry'
                : 'Probe needs attention',
            detail: [
              if (recovering && state.nextRetryDelay != null)
                'Retry delay: ${state.nextRetryDelay!.inSeconds} s.',
              for (final error in errors) '${error.key}: ${error.value}',
            ].join('\n'),
            icon: recovering ? Icons.sync_problem : Icons.info_outline,
          ),
      ],
    );
  }
}

String distanceCm(double? value) =>
    value == null ? '—' : '${(value * 100).round()} cm';
String vitalValue(num? value) {
  if (value == null) return '—';
  return value == value.roundToDouble()
      ? value.round().toString()
      : value.toString();
}

String opticalStatus(RescueState state) {
  if (state.opticalStreamFreshness == StreamFreshness.stale) return 'Stale';
  return switch (state.opticalContactState) {
    OpticalContactState.noContact =>
      state.currentAssessmentState == AssessmentPhase.contactEnded
          ? 'Contact ended'
          : 'No contact',
    OpticalContactState.acquiring =>
      state.currentAssessmentState == AssessmentPhase.contactCandidate
          ? 'Contact candidate'
          : 'Acquiring',
    OpticalContactState.validMeasurement => 'Valid',
    OpticalContactState.poorSignal => 'Weak signal',
    OpticalContactState.sensorError => 'Sensor error',
    OpticalContactState.unavailable =>
      state.isConnected ? 'Unavailable' : 'Awaiting probe',
  };
}

Color opticalColor(RescueState state, StitchColors c) {
  if (state.opticalContactState == OpticalContactState.sensorError)
    return c.error;
  if (state.opticalStreamFreshness == StreamFreshness.stale) return c.caution;
  return switch (state.opticalContactState) {
    OpticalContactState.validMeasurement => c.primary,
    OpticalContactState.poorSignal ||
    OpticalContactState.acquiring => c.caution,
    _ => c.muted,
  };
}

String telemetryAge(DateTime? timestamp) {
  if (timestamp == null) return '—';
  final age = DateTime.now().difference(timestamp);
  if (age.inSeconds <= 0) return 'Now';
  if (age.inMinutes < 1) return '${age.inSeconds}s ago';
  if (age.inHours < 1) return '${age.inMinutes}m ago';
  return ResQsenseFormatters.formatClockTime(timestamp);
}

class InstrumentMeter extends StatelessWidget {
  const InstrumentMeter({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    this.large = false,
  });
  final String label, unit;
  final num? value;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: StitchType.labelMd.copyWith(color: c.muted)),
        const SizedBox(height: StitchSpace.xs),
        Wrap(
          spacing: large ? StitchSpace.sm : StitchSpace.xs,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            Text(
              vitalValue(value),
              style: (large ? StitchType.monoDisplay : StitchType.monoLg)
                  .copyWith(color: value == null ? c.muted : c.text),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: StitchSpace.xs),
              child: Text(
                unit,
                style: (large ? StitchType.titleMd : StitchType.labelSm)
                    .copyWith(color: c.muted),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class OpticalSummary extends StatelessWidget {
  const OpticalSummary({super.key, required this.state, this.livePage = false});
  final RescueState state;
  final bool livePage;

  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);
    return InstrumentPanel(
      child: Column(
        children: [
          InstrumentLine(
            leading: livePage
                ? Row(
                    children: [
                      Icon(Icons.favorite_border, size: 16, color: c.muted),
                      const SizedBox(width: StitchSpace.sm),
                      const Flexible(
                        child: Text(
                          'Optical Summary',
                          style: StitchType.titleMd,
                        ),
                      ),
                    ],
                  )
                : const Text('Optical Assessment', style: StitchType.titleMd),
            trailing: Text(
              opticalStatus(state),
              textAlign: TextAlign.end,
              style: StitchType.monoSm.copyWith(color: opticalColor(state, c)),
            ),
          ),
          const SizedBox(height: StitchSpace.md),
          Divider(height: 1, color: c.line),
          const SizedBox(height: StitchSpace.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: InstrumentMeter(
                  label: 'Heart rate',
                  value: state.vitalReading.heartRateBpm,
                  unit: 'BPM',
                ),
              ),
              const SizedBox(width: StitchSpace.lg),
              Expanded(
                child: InstrumentMeter(
                  label: 'Est. SpO₂',
                  value: state.vitalReading.spo2Percent,
                  unit: '%',
                ),
              ),
            ],
          ),
          if (livePage) ...[
            const SizedBox(height: StitchSpace.md),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'MAX30100 operates independently from radar.',
                style: StitchType.labelMd.copyWith(color: c.muted),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
