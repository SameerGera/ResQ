import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'contracts/rescue_repository.dart';
import 'screens/resqsense_shell.dart';
import 'theme/resqsense_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);
  runApp(const ResQsenseApp());
}

class ResQsenseApp extends StatefulWidget {
  const ResQsenseApp({
    super.key,
    this.repository,
    this.stateOverride,
    this.historyOverride,
    this.discoveredDevicesOverride,
  });

  /// Provided at CP-07 when the real mobile backend repository is wired in.
  final RescueRepository? repository;

  /// Optional immutable state overrides for widget verification tests.
  final RescueState? stateOverride;
  final List<DetectionEvent>? historyOverride;
  final List<RescueDevice>? discoveredDevicesOverride;

  @override
  State<ResQsenseApp> createState() => _ResQsenseAppState();
}

class _ResQsenseAppState extends State<ResQsenseApp> {
  final ValueNotifier<ThemeMode> _themeMode = ValueNotifier<ThemeMode>(
    ThemeMode.system,
  );

  @override
  void dispose() {
    _themeMode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _themeMode,
      builder: (BuildContext context, ThemeMode mode, _) {
        return MaterialApp(
          title: 'ResQsense',
          debugShowCheckedModeBanner: false,
          theme: ResQsenseTheme.light(),
          darkTheme: ResQsenseTheme.dark(),
          themeMode: mode,
          home: ResQsenseShell(
            repository: widget.repository,
            stateOverride: widget.stateOverride,
            historyOverride: widget.historyOverride,
            discoveredDevicesOverride: widget.discoveredDevicesOverride,
            themeMode: mode,
            onThemeModeChanged: (ThemeMode next) => _themeMode.value = next,
          ),
        );
      },
    );
  }
}