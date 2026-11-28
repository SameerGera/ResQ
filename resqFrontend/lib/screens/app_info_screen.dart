import 'package:flutter/material.dart';

import '../contracts/rescue_repository.dart';
import '../theme/resqsense_theme.dart';
import '../utils/formatters.dart';

class AppInfoScreen extends StatelessWidget {
  const AppInfoScreen({
    super.key,
    required this.state,
    required this.isBackendIntegrated,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final RescueState state;
  final bool isBackendIntegrated;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('App Info & Diagnostics'),
      ),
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
                    style: TextStyle(fontSize: 12, color: c.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<ThemeMode>(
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
                  _DiagRow(label: 'Application', value: 'ResQsense (Android BLE)'),
                  _DiagRow(
                    label: 'Expected probe name',
                    value: kResQsenseAdvertisedName,
                  ),
                  _DiagRow(
                    label: 'Repository integration',
                    value: isBackendIntegrated
                        ? 'Connected to RescueRepository'
                        : 'Pending CP-07 (CP-01–CP-06 not yet integrated)',
                  ),
                  _DiagRow(
                    label: 'BLE connection state',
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
                    value: state.recoverableError == null
                        ? 'None'
                        : '${state.recoverableError!.code}: ${state.recoverableError!.message}',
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
                      color: c.textSecondary,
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
  const _DiagRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ResQsenseColors c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
      ),
    );
  }
}