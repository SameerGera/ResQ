import 'package:flutter/material.dart';

import '../contracts/rescue_repository.dart';
import '../theme/resqsense_theme.dart';
import '../utils/formatters.dart';
import '../widgets/status_badge.dart';

class DeviceManagementScreen extends StatefulWidget {
  const DeviceManagementScreen({
    super.key,
    required this.state,
    required this.discoveredDevices,
    required this.isScanning,
    required this.isBackendIntegrated,
    this.onStartScan,
    this.onStopScan,
    this.onConnect,
    this.onDisconnect,
    this.isBusy = false,
  });

  final RescueState state;
  final List<RescueDevice> discoveredDevices;
  final bool isScanning;
  final bool isBackendIntegrated;
  final VoidCallback? onStartScan;
  final VoidCallback? onStopScan;
  final ValueChanged<String>? onConnect;
  final VoidCallback? onDisconnect;
  final bool isBusy;

  @override
  State<DeviceManagementScreen> createState() => _DeviceManagementScreenState();
}

class _DeviceManagementScreenState extends State<DeviceManagementScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scanPulseController;

  @override
  void initState() {
    super.initState();
    _scanPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.isScanning) {
      _scanPulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant DeviceManagementScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isScanning && !_scanPulseController.isAnimating) {
      _scanPulseController.repeat(reverse: true);
    } else if (!widget.isScanning && _scanPulseController.isAnimating) {
      _scanPulseController.stop();
      _scanPulseController.value = 0;
    }
  }

  @override
  void dispose() {
    _scanPulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;
    final RescueDevice? connected = widget.state.connectedDevice;

    return Column(
      children: <Widget>[
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.bluetooth_rounded,
                            size: 22,
                            color: c.textPrimary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Active probe connection',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      StatusBadge(
                        icon: Icons.link_rounded,
                        label: ResQsenseFormatters.connectionLabel(
                          widget.state.connectionState,
                        ),
                        foregroundColor:
                            widget.state.connectionState ==
                                    ConnectionStatus.connectionLost
                                ? c.alarmRed
                                : (widget.state.isConnected
                                    ? c.primaryNavy
                                    : c.inactiveGrey),
                        backgroundColor:
                            widget.state.connectionState ==
                                    ConnectionStatus.connectionLost
                                ? c.alarmTint
                                : (widget.state.isConnected
                                    ? c.secondaryTint
                                    : c.inactiveTint),
                      ),
                      const SizedBox(height: 12),
                      _DeviceInfoRow(
                        label: 'Device name',
                        value: connected?.name ?? 'None',
                      ),
                      const SizedBox(height: 6),
                      _DeviceInfoRow(
                        label: 'Device identifier',
                        value: connected?.id ?? 'Unavailable',
                      ),
                      const SizedBox(height: 6),
                      _DeviceInfoRow(
                        label: 'Last valid packet',
                        value: ResQsenseFormatters.formatClockTime(
                          widget.state.lastValidPacketTime,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _DeviceInfoRow(
                        label: 'Stream freshness',
                        value:
                            'Radar: ${ResQsenseFormatters.freshnessLabel(widget.state.radarStreamFreshness)} • Optical: ${ResQsenseFormatters.freshnessLabel(widget.state.opticalStreamFreshness)}',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'BLE GATT single-link mode: one connected phone per ESP32 ($kResQsenseAdvertisedName).',
                        style: TextStyle(fontSize: 12, color: c.textSecondary),
                      ),
                      if (connected != null &&
                          widget.onDisconnect != null) ...<Widget>[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed:
                                widget.isBusy ? null : widget.onDisconnect,
                            icon: const Icon(Icons.bluetooth_disabled_rounded),
                            label: const Text('Disconnect Device'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'Nearby BLE devices',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (widget.isScanning)
                    FadeTransition(
                      opacity: Tween<double>(begin: 0.45, end: 1.0)
                          .animate(_scanPulseController),
                      child: StatusBadge(
                        icon: Icons.radar_rounded,
                        label: 'Scanning',
                        foregroundColor: c.primaryNavy,
                        backgroundColor: c.secondaryTint,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (widget.discoveredDevices.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      widget.isBackendIntegrated
                          ? (widget.isScanning
                              ? 'Scanning for nearby BLE devices advertising $kResQsenseAdvertisedName…'
                              : 'No BLE devices discovered yet. Tap Scan for Devices to search.')
                          : 'BLE discovery requires CP-01 (Android BLE permissions and scan) and CP-07 repository integration.',
                      style: TextStyle(fontSize: 14, color: c.textSecondary),
                    ),
                  ),
                )
              else
                ...widget.discoveredDevices.map((RescueDevice device) {
                  final bool isThisConnected = connected?.id == device.id &&
                      widget.state.isConnected;
                  final bool anotherConnected =
                      connected != null && connected.id != device.id;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      Flexible(
                                        child: Text(
                                          device.name.isEmpty
                                              ? 'Unnamed BLE device'
                                              : device.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                      ),
                                      if (device.isRecognizedResQsense) ...<Widget>[
                                        const SizedBox(width: 8),
                                        StatusBadge(
                                          icon: Icons.verified_rounded,
                                          label: 'ResQsense probe',
                                          foregroundColor: c.primaryNavy,
                                          backgroundColor: c.secondaryTint,
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'ID: ${device.id} • Signal: ${ResQsenseFormatters.formatRssi(device.rssiDbm)}',
                                    style: ResQsenseTheme.tabularBodyStyle(
                                      c.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            OutlinedButton(
                              onPressed: (widget.onConnect == null ||
                                      widget.isBusy ||
                                      isThisConnected ||
                                      anotherConnected ||
                                      widget.state.connectionState ==
                                          ConnectionStatus.connecting)
                                  ? null
                                  : () => widget.onConnect!(device.id),
                              child: Text(
                                isThisConnected ? 'Connected' : 'Connect',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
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
            onPressed: widget.isScanning
                ? widget.onStopScan
                : widget.onStartScan,
            icon: Icon(
              widget.isScanning
                  ? Icons.stop_rounded
                  : Icons.bluetooth_searching_rounded,
            ),
            label: Text(
              widget.isScanning ? 'Stop BLE Scan' : 'Scan for BLE Devices',
            ),
          ),
        ),
      ],
    );
  }
}

class _DeviceInfoRow extends StatelessWidget {
  const _DeviceInfoRow({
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
        Text(label, style: TextStyle(fontSize: 13, color: c.textSecondary)),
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