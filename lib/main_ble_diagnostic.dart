import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:material_ui/material_ui.dart';

import 'data/models/rescue_device.dart';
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
  late final BleDiscoveryService _discovery;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _discovery = BleDiscoveryService();
    _discovery.start();
    _discovery.refreshReadiness();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _discovery.setForeground(true);
      _discovery.refreshReadiness();
      return;
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _discovery.setForeground(false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _discovery.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ResQsense BLE diagnostic',
      home: BleDiagnosticPage(discovery: _discovery),
    );
  }
}

class BleDiagnosticPage extends StatelessWidget {
  const BleDiagnosticPage({super.key, required this.discovery});

  final BleDiscoveryService discovery;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ResQsense BLE discovery')),
      body: StreamBuilder<DiscoverySnapshot>(
        stream: discovery.snapshots,
        initialData: discovery.snapshot,
        builder: (context, snapshot) {
          final data = snapshot.data ?? discovery.snapshot;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Permission: ${data.permission.name}'),
              Text('BLE: ${_bleLabel(data.bleStatus)}'),
              Text('Phase: ${data.phase.name}'),
              Text('Scan in progress: ${data.scanInProgress}'),
              if (data.errorMessage != null)
                Text('Error: ${data.errorMessage}'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton(
                    onPressed: data.scanInProgress ? null : discovery.startScan,
                    child: const Text('Start Scan'),
                  ),
                  ElevatedButton(
                    onPressed: data.scanInProgress ? discovery.stopScan : null,
                    child: const Text('Stop Scan'),
                  ),
                  if (data.phase == DiscoveryPhase.permissionPermanentlyDenied)
                    ElevatedButton(
                      onPressed: discovery.openSettings,
                      child: const Text('Open Settings'),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const Text('ResQsense candidates'),
              if (data.candidates.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('No matching devices observed.'),
                ),
              ...data.candidates.map(_deviceTile),
            ],
          );
        },
      ),
    );
  }

  Widget _deviceTile(RescueDevice device) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        device.advertisedName.isEmpty ? '(no name)' : device.advertisedName,
      ),
      subtitle: Text(
        'id=${device.id}\n'
        'RSSI=${device.rssiDbm} dBm\n'
        'canonical service advertised=${device.advertisesCanonicalService}',
      ),
    );
  }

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
