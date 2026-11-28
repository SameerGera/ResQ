import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'core/protocol/wifi_transport.dart';
import 'data/models/detection_event.dart';
import 'data/models/rescue_state.dart';
import 'data/repositories/rescue_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WifiDiagnosticApp());
}

class WifiDiagnosticApp extends StatefulWidget {
  const WifiDiagnosticApp({super.key});

  @override
  State<WifiDiagnosticApp> createState() => _WifiDiagnosticAppState();
}

class _WifiDiagnosticAppState extends State<WifiDiagnosticApp>
    with WidgetsBindingObserver {
  late final RescueRepository _repository;
  late final TextEditingController _endpointController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _repository = RescueRepository();
    _endpointController = TextEditingController(
      text: WifiTransport.defaultUri.toString(),
    );
    _repository.start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _repository.setForeground(true);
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
    _endpointController.dispose();
    unawaited(_repository.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ResQsense Wi-Fi diagnostic',
      home: Scaffold(
        appBar: AppBar(title: const Text('ResQsense Wi-Fi diagnostic')),
        body: StreamBuilder<RescueState>(
          stream: _repository.state,
          initialData: _repository.current,
          builder: (context, snapshot) {
            final data = snapshot.data ?? _repository.current;
            return _DiagnosticBody(
              data: data,
              repository: _repository,
              endpointController: _endpointController,
            );
          },
        ),
      ),
    );
  }
}

class _DiagnosticBody extends StatelessWidget {
  const _DiagnosticBody({
    required this.data,
    required this.repository,
    required this.endpointController,
  });

  final RescueState data;
  final RescueRepository repository;
  final TextEditingController endpointController;

  @override
  Widget build(BuildContext context) {
    final connecting = data.connection == ConnectionPhase.connecting;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Join Android Wi-Fi settings to SSID ${data.ssid}. '
          'No internet is required. Joining the SSID is not telemetry.',
        ),
        const SizedBox(height: 8),
        Text('Connection: ${data.connection.name}'),
        Text('Endpoint: ${data.endpoint}'),
        Text('HTTP status: ${_n(data.httpStatus)}'),
        Text('Protocol compatible: ${data.protocolCompatible}'),
        Text(
          'Last telemetry: ${data.lastTelemetrySuccessAt?.toIso8601String() ?? 'none'}',
        ),
        Text('Next retry: ${data.nextRetryDelay?.inMilliseconds ?? 'none'} ms'),
        Text(
          'Radar freshness: ${data.radarFresh}  Optical freshness: ${data.vitalsFresh}',
        ),
        if (data.errorMessage != null) Text('Error: ${data.errorMessage}'),
        TextField(
          controller: endpointController,
          decoration: const InputDecoration(
            labelText: 'Telemetry URL (provisional)',
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ElevatedButton(
              onPressed:
                  connecting || data.connection == ConnectionPhase.recovering
                  ? null
                  : () {
                      final uri = Uri.tryParse(endpointController.text.trim());
                      if (uri == null || !uri.hasScheme) {
                        return;
                      }
                      repository.setEndpoint(uri);
                      repository.connect(uri);
                    },
              child: const Text('Connect'),
            ),
            ElevatedButton(
              onPressed: data.connection == ConnectionPhase.disconnected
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
          ],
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
        _assessment(data),
        const Divider(),
        _health(data),
        const Divider(),
        _history(data),
      ],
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Device information'),
        Text('SSID: ${state.ssid}'),
        Text('Firmware: ${info?.firmwareVersion ?? 'unavailable'}'),
        Text('Boot id: ${info?.bootIdentifier ?? 'unavailable'}'),
        Text('Protocol: ${info?.header.protocolVersion ?? 'unavailable'}'),
        Text('Sequence: ${_n(info?.header.sequenceNumber)}'),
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
      ],
    );
  }

  Widget _vitals(RescueState state) {
    final packet = state.vitalsFresh ? state.vitals : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Optical (firmware)'),
        Text(
          'Availability: ${_availability(state.vitalsFresh, packet != null)}',
        ),
        Text('Contact: ${packet?.contact.name ?? 'unavailable'}'),
        Text('Measurement: ${packet?.status.name ?? 'unavailable'}'),
        Text('Contact episode: ${_n(packet?.contactEpisode)}'),
        Text(
          'Acquisition duration s: ${_n(packet?.acquisitionDurationSeconds)}',
        ),
      ],
    );
  }

  Widget _assessment(RescueState state) {
    final active = state.activeAssessment;
    final latest = state.latestAssessment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Assessment'),
        Text('Phase: ${state.assessmentPhase.name}'),
        Text(
          'Active episode: ${_n(active?.contactEpisode)} '
          '${active?.completion.name ?? 'none'}',
        ),
        Text(
          'Live HR BPM: ${state.liveHeartRateBpm?.toStringAsFixed(1) ?? 'unavailable'}',
        ),
        Text('Live SpO2 %: ${_n(state.liveSpo2Percent)}'),
        Text(
          'Historical HR BPM (not live): '
          '${state.historicalHeartRateBpm?.toStringAsFixed(1) ?? 'none'}',
        ),
        Text(
          'Historical SpO2 % (not live): ${_n(state.historicalSpo2Percent)}',
        ),
        Text(
          'Historical measured at: '
          '${state.historicalMeasuredAt?.toIso8601String() ?? 'none'}',
        ),
        Text(
          'Latest assessment: ${latest?.observedAt.toIso8601String() ?? 'none'}',
        ),
        Text(
          'Unconfirmed detection ref: '
          '${latest?.unconfirmedDetectionEventId ?? 'none'}',
        ),
        Text('Assessment records: ${state.recentAssessments.length}'),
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
        Text('Decode rejects: ${state.decodeRejectCount}'),
      ],
    );
  }

  Widget _history(RescueState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Persisted history'),
        Text('Database ready: ${state.databaseReady}'),
        Text('Persisted detections: ${state.persistedDetectionCount}'),
        Text('Persisted assessments: ${state.persistedAssessmentCount}'),
        if (state.storageError != null)
          Text('Storage error: ${state.storageError}'),
        const Text('In-memory detections (not live radar):'),
        ...state.recentDetections.reversed
            .take(3)
            .map(
              (event) => Text(
                '${event.observedAt.toIso8601String()} ep=${event.episode}',
              ),
            ),
        const Text('In-memory assessments (not live vitals):'),
        ...state.recentAssessments.reversed
            .take(3)
            .map(
              (record) => Text(
                '${record.observedAt.toIso8601String()} ${record.phase.name}',
              ),
            ),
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
}
