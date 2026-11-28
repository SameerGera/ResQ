import 'package:flutter/material.dart';

import '../contracts/presentation_state.dart';
import '../theme/stitch_theme.dart';
import '../utils/formatters.dart';
import '../widgets/stitch_instruments.dart';
import '../widgets/stitch_radar.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.state,
    required this.isBusy,
    this.onConnect,
    this.onDisconnect,
    this.notice,
  });
  final RescueState state;
  final bool isBusy;
  final VoidCallback? onConnect, onDisconnect;
  final Widget? notice;

  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);
    final alert = state.alarmState == AlarmStatus.active;
    final status = state.monitoringActive && state.isConnected
        ? 'Connected • Monitoring'
        : ResQsenseFormatters.connectionLabel(state.connectionState);
    return InstrumentPage(
      key: const PageStorageKey('overview'),
      notice: notice,
      children: [
        if (!alert)
          InstrumentLine(
            leading: Row(
              children: [
                Icon(
                  state.isConnected ? Icons.sensors : Icons.wifi_off,
                  size: 16,
                  color: state.isConnected ? c.primary : c.muted,
                ),
                const SizedBox(width: StitchSpace.sm),
                Flexible(child: Text(status, style: StitchType.label)),
              ],
            ),
            trailing: Text(
              state.alarmState == AlarmStatus.acknowledged && state.isConnected
                  ? 'Alert seen'
                  : state.lastValidPacketTime == null
                  ? 'No link'
                  : telemetryAge(state.lastValidPacketTime),
              style: StitchType.monoSm.copyWith(color: c.muted),
            ),
          ),
        RadarInstrument(state: state),
        InstrumentAction(
          label: state.canDisconnect
              ? (state.monitoringActive
                    ? 'Disconnect from Probe'
                    : 'Cancel Connection')
              : 'Connect to Probe',
          icon: state.canDisconnect ? Icons.pause : Icons.sensors,
          kind: alert
              ? InstrumentActionKind.secondary
              : InstrumentActionKind.primary,
          onPressed: isBusy
              ? null
              : (state.canDisconnect ? onDisconnect : onConnect),
        ),
        OpticalSummary(state: state),
        Semantics(
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: StitchSpace.xs,
            runSpacing: StitchSpace.xs,
            children: [
              Icon(Icons.info_outline, size: 14, color: c.muted),
              Text(
                'Experimental prototype – not a medical device.',
                textAlign: TextAlign.center,
                style: StitchType.labelMd.copyWith(color: c.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
