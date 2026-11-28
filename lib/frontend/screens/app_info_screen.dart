import 'package:flutter/material.dart';

import '../contracts/presentation_state.dart';
import '../theme/stitch_theme.dart';
import '../utils/formatters.dart';

class AppInfoScreen extends StatelessWidget {
  const AppInfoScreen({
    super.key,
    required this.state,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final RescueState state;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('App Info & Diagnostics')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Display appearance',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Select sunlight-readable Light mode, dimmed Night mode, or system Auto.',
                    style: TextStyle(fontSize: 12, color: c.muted),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<ThemeMode>(
                    direction:
                        MediaQuery.textScalerOf(context).scale(14) > 18 ||
                            MediaQuery.sizeOf(context).width < 340
                        ? Axis.vertical
                        : Axis.horizontal,
                    style: const ButtonStyle(
                      minimumSize: WidgetStatePropertyAll(Size(48, 48)),
                    ),
                    segments: const <ButtonSegment<ThemeMode>>[
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_rounded),
                        label: Text('Auto'),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_rounded),
                        label: Text('Light'),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_rounded),
                        label: Text('Dark'),
                      ),
                    ],
                    selected: <ThemeMode>{themeMode},
                    onSelectionChanged: (Set<ThemeMode> selection) {
                      if (selection.isNotEmpty) {
                        onThemeModeChanged(selection.first);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'System & integration status',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  const _DiagRow(
                    label: 'Application',
                    value: 'ResQsense (Android Wi-Fi)',
                  ),
                  _DiagRow(label: 'Probe Wi-Fi', value: state.ssid),
                  _DiagRow(
                    label: 'Telemetry endpoint',
                    value: state.endpoint.toString(),
                  ),
                  _DiagRow(
                    label: 'Telemetry connection',
                    value: ResQsenseFormatters.connectionLabel(
                      state.connectionState,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Diagnostics (raw state)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  _DiagRow(
                    label: 'Monitoring active',
                    value: state.monitoringActive ? 'true' : 'false',
                  ),
                  _DiagRow(
                    label: 'Radar state / health',
                    value:
                        '${ResQsenseFormatters.radarStateLabel(state.radarReading.detectionState)} / ${ResQsenseFormatters.sensorHealthLabel(state.radarHealth)}',
                  ),
                  _DiagRow(
                    label: 'Radar freshness',
                    value: ResQsenseFormatters.freshnessLabel(
                      state.radarStreamFreshness,
                    ),
                  ),
                  _DiagRow(
                    label: 'Optical state / health',
                    value:
                        '${ResQsenseFormatters.opticalContactLabel(state.opticalContactState)} / ${ResQsenseFormatters.sensorHealthLabel(state.opticalHealth)}',
                  ),
                  _DiagRow(
                    label: 'Optical freshness',
                    value: ResQsenseFormatters.freshnessLabel(
                      state.opticalStreamFreshness,
                    ),
                  ),
                  _DiagRow(
                    label: 'Assessment state',
                    value: ResQsenseFormatters.assessmentLabel(
                      state.currentAssessmentState,
                    ),
                  ),
                  _DiagRow(
                    label: 'Alarm state',
                    value: ResQsenseFormatters.alarmLabel(state.alarmState),
                  ),
                  _DiagRow(
                    label: 'Last valid packet',
                    value: ResQsenseFormatters.formatDateAndTime(
                      state.lastValidPacketTime,
                    ),
                  ),
                  _DiagRow(
                    label: 'Recoverable error',
                    value: state.errors.isEmpty
                        ? 'None'
                        : state.errors.entries
                              .map((error) => '${error.key}: ${error.value}')
                              .join('\n'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Operational limitations',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• $kExperimentalDisclaimer\n'
                    '• Radar reports possible human presence, not confirmed identity.\n'
                    '• No radar detection does not establish absence of humans.\n'
                    '• MAX30100 requires accessible tissue contact; failed pulse acquisition does not establish death.\n'
                    '• Foreground monitoring only; one connected phone per ESP32.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: c.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiagRow extends StatelessWidget {
  const _DiagRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = StitchColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(label, style: TextStyle(fontSize: 13, color: c.muted)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: StitchType.monoSm.copyWith(color: c.text),
            ),
          ),
        ],
      ),
    );
  }
}
