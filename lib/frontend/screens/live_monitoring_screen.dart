import 'package:flutter/material.dart';

import '../contracts/presentation_state.dart';
import '../theme/stitch_theme.dart';
import '../utils/formatters.dart';
import '../widgets/stitch_instruments.dart';
import '../widgets/stitch_radar.dart';

class LiveMonitoringScreen extends StatelessWidget {
  const LiveMonitoringScreen({super.key, required this.state, this.notice});
  final RescueState state;
  final Widget? notice;

  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);
    return InstrumentPage(
      key: const PageStorageKey('live'),
      notice: notice,
      children: [
        RadarInstrument(state: state, livePage: true),
        InstrumentPanel(
          background: c.low,
          padding: const EdgeInsets.symmetric(
            horizontal: StitchSpace.lg,
            vertical: StitchSpace.md,
          ),
          child: InstrumentLine(
            leading: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'LD2410D • ${ResQsenseFormatters.sensorHealthLabel(state.radarHealth)}',
                  style: StitchType.labelMd,
                ),
                const SizedBox(height: StitchSpace.xs),
                Text(
                  'Distance only; no directional bearing',
                  style: StitchType.body.copyWith(color: c.muted),
                ),
              ],
            ),
            trailing: Text(
              state.radarStreamFreshness == StreamFreshness.fresh
                  ? '1.0 Hz'
                  : ResQsenseFormatters.freshnessLabel(
                      state.radarStreamFreshness,
                    ),
              style: StitchType.monoSm.copyWith(
                color: state.radarStreamFreshness == StreamFreshness.stale
                    ? c.caution
                    : state.radarStreamFreshness == StreamFreshness.fresh
                    ? c.primary
                    : c.muted,
              ),
              semanticsLabel:
                  state.radarStreamFreshness == StreamFreshness.fresh
                  ? '1 Hz polling target'
                  : null,
            ),
          ),
        ),
        OpticalSummary(state: state, livePage: true),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: StitchSpace.md,
          runSpacing: StitchSpace.xs,
          children: [
            Text('✓ Live', style: StitchType.labelSm.copyWith(color: c.muted)),
            Text(
              '◷ Stale',
              style: StitchType.labelSm.copyWith(color: c.caution),
            ),
            Text(
              '— Unavailable',
              style: StitchType.labelSm.copyWith(color: c.muted),
            ),
          ],
        ),
      ],
    );
  }
}
