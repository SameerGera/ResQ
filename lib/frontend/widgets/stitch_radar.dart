import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../contracts/presentation_state.dart';
import '../theme/stitch_theme.dart';
import '../utils/formatters.dart';
import 'stitch_instruments.dart';

class RadarInstrument extends StatelessWidget {
  const RadarInstrument({
    super.key,
    required this.state,
    this.livePage = false,
  });
  final RescueState state;
  final bool livePage;

  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);
    final radar = state.radarReading;
    final stale = state.radarStreamFreshness == StreamFreshness.stale;
    final offline = !state.isConnected && !stale;
    final detected =
        radar.detectionState == RadarDetectionState.possibleTargetDetected;
    final noTarget =
        radar.detectionState == RadarDetectionState.noTargetDetected;
    final failed = state.radarHealth == SensorHealth.error;
    final generic = detected && radar.genericDistanceMeters != null;
    final distance = radar.genericDistanceMeters ??
        radar.movingDistanceMeters ?? radar.stationaryDistanceMeters;
    final pulse =
        !livePage &&
        state.monitoringActive &&
        state.isConnected &&
        state.radarStreamFreshness == StreamFreshness.fresh &&
        !detected &&
        !failed;
    final headline = detected
        ? distance == null
              ? 'Possible presence'
              : distanceCm(distance)
        : failed
        ? 'Radar error'
        : stale
        ? 'Radar stale'
        : offline
        ? 'Radar offline'
        : noTarget
        ? 'No target'
        : 'Radar unavailable';
    final subtitle = generic
        ? 'Human presence detected'
        : detected && distance != null
        ? (livePage
              ? ResQsenseFormatters.radarMotionLabel(radar.motionState)
              : 'Possible presence')
        : noTarget
        ? 'Distance only'
        : null;

    return InstrumentPanel(
      background: offline && !livePage ? c.low : c.panel,
      radius: StitchSpace.panel,
      padding: const EdgeInsets.all(StitchSpace.xl),
      child: Column(
        children: [
          if (livePage || !offline)
            InstrumentLine(
              leading: livePage
                  ? Row(
                      children: [
                        Icon(
                          Icons.sensors,
                          size: 18,
                          color: detected || failed ? c.error : c.primary,
                        ),
                        const SizedBox(width: StitchSpace.sm),
                        const Flexible(
                          child: Text(
                            'Radar Presence',
                            style: StitchType.title,
                          ),
                        ),
                      ],
                    )
                  : Text(
                      'LD2410D RADAR',
                      style: StitchType.labelMd.copyWith(color: c.muted),
                    ),
              trailing: Text(
                stale
                    ? 'Stale'
                    : livePage || detected
                    ? telemetryAge(radar.timestamp)
                    : state.monitoringActive
                    ? '1.0 Hz'
                    : '—',
                style: StitchType.monoSm.copyWith(
                  color: stale ? c.caution : c.primary,
                ),
                semanticsLabel: !livePage && pulse
                    ? '1 Hz polling target'
                    : null,
              ),
            ),
          if (livePage || !offline) const SizedBox(height: StitchSpace.lg),
          LayoutBuilder(
            builder: (context, constraints) {
              final diameter = math.min(
                constraints.maxWidth,
                livePage
                    ? 224.0
                    : detected || offline
                    ? 192.0
                    : 208.0,
              );
              return ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: diameter,
                  maxWidth: diameter,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.square(
                      dimension: diameter,
                      child: ExcludeSemantics(
                        child: _RadarRings(
                          livePage: livePage,
                          offline: offline,
                          detected: detected,
                          pulse: pulse,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(StitchSpace.sm),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (offline && !failed) ...[
                            Icon(Icons.sensors_off, size: 22, color: c.outline),
                            const SizedBox(height: StitchSpace.xs),
                          ],
                          Text(
                            headline,
                            textAlign: TextAlign.center,
                            style:
                                (detected && distance != null
                                        ? StitchType.monoDisplay
                                        : offline
                                        ? StitchType.titleMd
                                        : StitchType.headline)
                                    .copyWith(
                                      color: failed
                                          ? c.onErrorPanel
                                          : stale
                                          ? c.caution
                                          : offline
                                          ? c.muted
                                          : c.text,
                                    ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: StitchSpace.xs),
                            Text(
                              subtitle,
                              textAlign: TextAlign.center,
                              style: StitchType.monoSm.copyWith(
                                color: detected ? c.onErrorPanel : c.muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          if (livePage) ...[
            const SizedBox(height: StitchSpace.lg),
            Divider(height: 1, color: c.line),
            const SizedBox(height: StitchSpace.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _RadarValue(
                    'Target state',
                    stale
                        ? 'Stale'
                        : generic
                        ? 'Unclassified'
                        : radar.motionState == null
                        ? '—'
                        : ResQsenseFormatters.radarMotionLabel(
                            radar.motionState,
                          ),
                  ),
                ),
                const SizedBox(width: StitchSpace.sm),
                Expanded(
                  child: _RadarValue(
                    'Moving',
                    distanceCm(radar.movingDistanceMeters),
                  ),
                ),
                const SizedBox(width: StitchSpace.sm),
                Expanded(
                  child: _RadarValue(
                    'Stationary',
                    distanceCm(radar.stationaryDistanceMeters),
                  ),
                ),
              ],
            ),
          ] else if (!detected) ...[
            const SizedBox(height: StitchSpace.lg),
            Text(
              offline
                  ? 'Join ${state.ssid} in Android Wi-Fi settings, then connect to begin telemetry.'
                  : 'Absence of radar return does not confirm absence of life.',
              textAlign: TextAlign.center,
              style: StitchType.body.copyWith(color: c.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _RadarValue extends StatelessWidget {
  const _RadarValue(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: StitchType.labelSm.copyWith(color: c.muted)),
        const SizedBox(height: StitchSpace.xs),
        Text(value, style: StitchType.monoMd.copyWith(color: c.text)),
      ],
    );
  }
}

class _RadarRings extends StatefulWidget {
  const _RadarRings({
    required this.livePage,
    required this.offline,
    required this.detected,
    required this.pulse,
  });
  final bool livePage, offline, detected, pulse;

  @override
  State<_RadarRings> createState() => _RadarRingsState();
}

class _RadarRingsState extends State<_RadarRings>
    with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  void _syncAnimation() {
    final animate =
        widget.pulse &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.of(context);
    if (animate && !_sweep.isAnimating) _sweep.repeat();
    if (!animate && _sweep.isAnimating) _sweep.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant _RadarRings oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _RingPainter(
        livePage: widget.livePage,
        offline: widget.offline,
        detected: widget.detected,
        colors: StitchColors.of(context),
        pulse: widget.pulse,
        sweep: _sweep,
        reducedMotion: MediaQuery.disableAnimationsOf(context),
      ),
    ),
  );
}

/// Geometry and dashed strokes translated from the inline Stitch SVGs.
class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.livePage,
    required this.offline,
    required this.detected,
    required this.colors,
    required this.pulse,
    required this.sweep,
    required this.reducedMotion,
  }) : super(repaint: pulse && !reducedMotion ? sweep : null);
  final bool livePage, offline, detected, pulse, reducedMotion;
  final StitchColors colors;
  final Animation<double> sweep;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.shortestSide / (livePage ? 220 : 200);
    final center = size.center(Offset.zero);
    final nominal = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit
      ..color = colors.line;
    if (offline && !livePage) {
      for (final base in [88, 58, 28]) {
        final rect = Rect.fromCircle(center: center, radius: base * unit);
        for (
          var distance = 0.0;
          distance < 2 * math.pi * base;
          distance += 10
        ) {
          canvas.drawArc(rect, distance / base, 4 / base, false, nominal);
        }
      }
      return;
    }
    final radii = livePage
        ? [98, 70, 46, 22]
        : detected
        ? [88, 60, 42, 22]
        : [88, 60, 32];
    for (var i = 0; i < radii.length; i++) {
      final highlighted = detected && i == 2;
      canvas.drawCircle(
        center,
        radii[i] * unit,
        highlighted
            ? (Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2.5 * unit
                ..color = colors.error)
            : nominal,
      );
    }
    if (pulse) {
      final fraction = reducedMotion ? 1.0 : 0.35 + 0.65 * sweep.value;
      final opacity = reducedMotion ? 0.25 : 0.55 * (1 - sweep.value);
      canvas.drawCircle(
        center,
        88 * unit * fraction,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5 * unit
          ..color = colors.primary.withValues(alpha: opacity),
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.livePage != livePage ||
      old.offline != offline ||
      old.detected != detected ||
      old.pulse != pulse ||
      old.reducedMotion != reducedMotion ||
      old.colors != colors;
}
