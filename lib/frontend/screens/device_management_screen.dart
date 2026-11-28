import 'package:flutter/material.dart';

import '../contracts/presentation_state.dart';
import '../theme/stitch_theme.dart';
import '../utils/formatters.dart';
import '../widgets/stitch_instruments.dart';

class DeviceManagementScreen extends StatelessWidget {
  const DeviceManagementScreen({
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
    final recovering = state.connectionState == ConnectionStatus.reconnecting;
    final failed = state.connectionState == ConnectionStatus.connectionLost;
    final accent = failed
        ? c.error
        : recovering
        ? c.caution
        : state.isConnected
        ? c.primary
        : c.muted;
    final time = state.lastValidPacketTime;
    return InstrumentPage(
      key: const PageStorageKey('devices'),
      notice: notice,
      children: [
        InstrumentPanel(
          radius: StitchSpace.panel,
          padding: const EdgeInsets.all(StitchSpace.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('ESP32-C6 Probe', style: StitchType.title),
                        const SizedBox(height: StitchSpace.xs),
                        Text(
                          '${state.isConnected ? 'Connected' : ResQsenseFormatters.connectionLabel(state.connectionState)} • ${state.ssid}',
                          style: StitchType.monoSm.copyWith(color: accent),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: StitchSpace.sm),
                  Icon(
                    state.isConnected ? Icons.wifi : Icons.wifi_off,
                    size: 22,
                    color: accent,
                  ),
                ],
              ),
              const SizedBox(height: StitchSpace.lg),
              Divider(height: 1, color: c.line),
              const SizedBox(height: StitchSpace.md),
              _ProbeDetail(
                'Last packet received',
                time == null
                    ? '—'
                    : '${ResQsenseFormatters.formatClockTime(time)} • ${telemetryAge(time)}',
              ),
              const SizedBox(height: StitchSpace.lg),
              InstrumentAction(
                label: state.canDisconnect
                    ? 'Disconnect Probe'
                    : 'Connect to Probe',
                kind: state.canDisconnect
                    ? InstrumentActionKind.secondary
                    : InstrumentActionKind.primary,
                onPressed: isBusy
                    ? null
                    : (state.canDisconnect ? onDisconnect : onConnect),
              ),
            ],
          ),
        ),
        InstrumentPanel(
          background: c.low,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Direct Wi-Fi Link', style: StitchType.titleMd),
              const SizedBox(height: StitchSpace.md),
              Text(
                '1. Open Android Wi-Fi settings and select ${state.ssid}.',
                style: StitchType.body.copyWith(color: c.muted),
              ),
              const SizedBox(height: StitchSpace.sm),
              Text(
                '2. Keep the connection if Android says internet is unavailable.',
                style: StitchType.body.copyWith(color: c.muted),
              ),
              const SizedBox(height: StitchSpace.sm),
              Text(
                '3. Return here and tap Connect to start.',
                style: StitchType.body.copyWith(color: c.muted),
              ),
            ],
          ),
        ),
        InstrumentDisclosure(
          key: const PageStorageKey('probe-details'),
          title: 'Probe details',
          initiallyExpanded: true,
          child: Column(
            children: [
              Divider(height: 1, color: c.line),
              const SizedBox(height: StitchSpace.md),
              _ProbeDetail('Address', state.endpoint.toString()),
              const SizedBox(height: StitchSpace.sm),
              _ProbeDetail('Firmware', state.firmwareVersion ?? 'Unavailable'),
              const SizedBox(height: StitchSpace.sm),
              _ProbeDetail(
                'LD2410D radar',
                ResQsenseFormatters.sensorHealthLabel(state.radarHealth),
                valueColor: state.radarHealth == SensorHealth.healthy
                    ? c.primary
                    : null,
              ),
              const SizedBox(height: StitchSpace.sm),
              _ProbeDetail(
                'MAX30100 optical',
                ResQsenseFormatters.sensorHealthLabel(state.opticalHealth),
                valueColor: state.opticalHealth == SensorHealth.healthy
                    ? c.primary
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProbeDetail extends StatelessWidget {
  const _ProbeDetail(this.label, this.value, {this.valueColor});
  final String label, value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);
    return InstrumentLine(
      leading: Text(label, style: StitchType.labelMd.copyWith(color: c.muted)),
      trailing: Text(
        value,
        textAlign: TextAlign.end,
        style: StitchType.monoSm.copyWith(color: valueColor ?? c.text),
      ),
    );
  }
}
