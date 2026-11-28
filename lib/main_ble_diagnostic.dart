import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:material_ui/material_ui.dart';

import 'data/models/detection_event.dart';
import 'data/models/rescue_device.dart';
import 'data/models/rescue_state.dart';
import 'data/repositories/rescue_repository.dart';
import 'services/ble_discovery_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BleDiagnosticApp());
}

class BleDiagnosticApp extends StatefulWidget {
  const BleDiagnosticApp({super.key});

  @override
  State<BleDiagnosticApp> createState() => _BleDiagnosticAppState();
}

class _BleDiagnosticAppState extends State<BleDiagnosticApp>
    with WidgetsBindingObserver {
  late final RescueRepository _repository;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _repository = RescueRepository();
    _repository.start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _repository.setForeground(true);
      _repository.refreshReadiness();
      return;
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _repository.setForeground(false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _repository.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ResQsense BLE diagnostic',
      home: BleDiagnosticPage(repository: _repository),
    );
  }
}

class BleDiagnosticPage extends StatelessWidget {
  const BleDiagnosticPage({super.key, required this.repository});

  final RescueRepository repository;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ResQsense BLE diagnostic')),
      body: StreamBuilder<RescueState>(
        stream: repository.state,
        initialData: repository.current,
        builder: (context, snapshot) {
          final data = snapshot.data ?? repository.current;
          final discovery = data.discovery;
          final connecting =
              data.connection == ConnectionPhase.connecting ||
              data.connection == ConnectionPhase.validatingGatt ||
              data.connection == ConnectionPhase.initializingTelemetry;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Permission: ${discovery.permission.name}'),
              Text('BLE: ${_bleLabel(discovery.bleStatus)}'),
              Text('Discovery: ${discovery.phase.name}'),
              Text('Connection: ${data.connection.name}'),
              Text('GATT/protocol compatible: ${data.protocolCompatible}'),
              Text('Decode rejects: ${data.decodeRejectCount}'),
              if (data.errorMessage != null)
                Text('Error: ${data.errorMessage}'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton(
                    onPressed: discovery.scanInProgress
                        ? null
                        : repository.startScan,
                    child: const Text('Start Scan'),
                  ),
                  ElevatedButton(
                    onPressed: discovery.scanInProgress
                        ? repository.stopScan
                        : null,
                    child: const Text('Stop Scan'),
                  ),
                  ElevatedButton(
                    onPressed: connecting || data.selectedDevice == null
                        ? null
                        : () => repository.connect(),
                    child: const Text('Connect'),
                  ),
                  ElevatedButton(
                    onPressed: connecting ? repository.cancelConnect : null,
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed:
                        data.connection == ConnectionPhase.disconnected ||
                            data.connection == ConnectionPhase.disconnecting
                        ? null
                        : repository.disconnect,
                    child: const Text('Disconnect'),
                  ),
                  ElevatedButton(
                    onPressed: data.alarmStatus == AlarmStatus.unacknowledged
                        ? repository.acknowledgeAlarm
                        : null,
                    child: const Text('Acknowledge Alarm'),
                  ),
                  if (discovery.phase ==
                      DiscoveryPhase.permissionPermanentlyDenied)
                    ElevatedButton(
                      onPressed: repository.openSettings,
                      child: const Text('Open Settings'),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const Text('ResQsense candidates'),
              if (discovery.candidates.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('No matching devices observed.'),
                ),
              ...discovery.candidates.map(
                (device) => _deviceTile(data, device),
              ),
              const Divider(),
              _alerts(data),
              const Divider(),
              _deviceInfo(data),
              const Divider(),
              _radar(data),
              const Divider(),
              _vitals(data),
              const Divider(),
              _health(data),
            ],
          );
        },
      ),
    );
  }

  Widget _deviceTile(RescueState state, RescueDevice device) {
    final selected = state.selectedDevice?.id == device.id;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      selected: selected,
      title: Text(
        device.advertisedName.isEmpty ? '(no name)' : device.advertisedName,
      ),
      subtitle: Text(
        'id=${device.id}\n'
        'RSSI=${device.rssiDbm} dBm\n'
        'canonical service advertised=${device.advertisesCanonicalService}',
      ),
      onTap: () => repository.selectDevice(device),
    );
  }

  Widget _alerts(RescueState state) {
    final latest = state.latestDetection;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Detection / alarm'),
        Text('Monitoring: ${state.monitoringActive}'),
        Text('Presence: ${state.presence.name}'),
        Text(
          'Current episode: ${_n(state.radarFresh ? state.radar?.detectionEpisode : null)}',
        ),
        Text('Alert: ${state.alarmStatus.name}'),
        Text(
          'Latest detection: ${latest?.observedAt.toIso8601String() ?? 'none'}',
        ),
        Text('Recent events: ${state.recentDetections.length}'),
        if (state.audioError != null) Text('Audio error: ${state.audioError}'),
        if (state.vibrationError != null)
          Text('Vibration error: ${state.vibrationError}'),
        ...state.recentDetections.reversed
            .take(5)
            .map(
              (event) => Text(
                'ep=${event.episode} ${event.target.name} ${event.observedAt.toIso8601String()}',
              ),
            ),
      ],
    );
  }

  Widget _deviceInfo(RescueState state) {
    final info = state.deviceInfo;
    final device = state.selectedDevice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Device information'),
        Text('Selected name: ${device?.advertisedName ?? 'none'}'),
        Text('Selected id: ${device?.id ?? 'none'}'),
        Text('Firmware: ${info?.firmwareVersion ?? 'unavailable'}'),
        Text('Boot id: ${info?.bootIdentifier ?? 'unavailable'}'),
        Text('Protocol: ${info?.header.protocolVersion ?? 'unavailable'}'),
      ],
    );
  }

  Widget _radar(RescueState state) {
    final packet = state.radarFresh ? state.radar : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Radar'),
        Text(
          'Availability: ${_availability(state.radarFresh, packet != null)}',
        ),
        Text('Health: ${packet?.health.name ?? 'unavailable'}'),
        Text('Target: ${packet?.target.name ?? 'unavailable'}'),
        Text('Presence: ${packet?.presence.name ?? 'unavailable'}'),
        Text('Moving distance cm: ${_n(packet?.movingDistanceCm)}'),
        Text('Stationary distance cm: ${_n(packet?.stationaryDistanceCm)}'),
        Text('Moving energy: ${_n(packet?.movingEnergy)}'),
        Text('Stationary energy: ${_n(packet?.stationaryEnergy)}'),
        Text('Detection episode: ${_n(packet?.detectionEpisode)}'),
        Text('Sequence: ${_n(packet?.header.sequenceNumber)}'),
      ],
    );
  }

  Widget _vitals(RescueState state) {
    final packet = state.vitalsFresh ? state.vitals : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Vitals'),
        Text(
          'Availability: ${_availability(state.vitalsFresh, packet != null)}',
        ),
        Text('Contact: ${packet?.contact.name ?? 'unavailable'}'),
        Text('Measurement: ${packet?.status.name ?? 'unavailable'}'),
        Text(
          'Heart rate BPM: ${packet?.heartRateBpm?.toStringAsFixed(1) ?? 'unavailable'}',
        ),
        Text('SpO2 %: ${_n(packet?.spo2Percent)}'),
        Text('Contact episode: ${_n(packet?.contactEpisode)}'),
        Text(
          'Acquisition duration s: ${_n(packet?.acquisitionDurationSeconds)}',
        ),
        Text('Sequence: ${_n(packet?.header.sequenceNumber)}'),
      ],
    );
  }

  Widget _health(RescueState state) {
    final packet = state.statusFresh ? state.deviceStatus : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Device health'),
        Text(
          'Availability: ${_availability(state.statusFresh, packet != null)}',
        ),
        Text('Radar sensor: ${packet?.radarHealth.name ?? 'unavailable'}'),
        Text('Optical sensor: ${packet?.opticalHealth.name ?? 'unavailable'}'),
      ],
    );
  }

  String _availability(bool fresh, bool hasPacket) {
    if (fresh && hasPacket) {
      return 'fresh';
    }
    if (!fresh) {
      return 'unavailable/stale';
    }
    return 'unavailable';
  }

  String _n(Object? value) => value == null ? 'unavailable' : '$value';

  String _bleLabel(BleStatus status) {
    switch (status) {
      case BleStatus.ready:
        return 'ready';
      case BleStatus.poweredOff:
        return 'powered off';
      case BleStatus.unauthorized:
        return 'unauthorized';
      case BleStatus.unsupported:
        return 'unsupported';
      case BleStatus.locationServicesDisabled:
        return 'location services disabled';
      case BleStatus.unknown:
        return 'unknown';
    }
  }
}
