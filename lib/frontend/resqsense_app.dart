import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/repositories/rescue_repository.dart';
import 'screens/resqsense_shell.dart';
import 'theme/stitch_theme.dart';

Future<void> runResQsense() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);
  runApp(const ResQsenseApp());
}

class ResQsenseApp extends StatefulWidget {
  const ResQsenseApp({super.key});

  @override
  State<ResQsenseApp> createState() => _ResQsenseAppState();
}

class _ResQsenseAppState extends State<ResQsenseApp>
    with WidgetsBindingObserver {
  late final RescueRepository _repository;
  final _themeMode = ValueNotifier(ThemeMode.dark);

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    _repository = RescueRepository()..start();
    binding.addObserver(this);
    _repository.setForeground(
      binding.lifecycleState == AppLifecycleState.resumed,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _repository.setForeground(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _themeMode.dispose();
    unawaited(_repository.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
    valueListenable: _themeMode,
    builder: (_, mode, _) => MaterialApp(
      title: 'ResQsense',
      debugShowCheckedModeBanner: false,
      theme: stitchTheme(Brightness.light),
      darkTheme: stitchTheme(Brightness.dark),
      themeAnimationDuration:
          MediaQuery.maybeOf(context)?.disableAnimations == true
          ? Duration.zero
          : const Duration(milliseconds: 150),
      themeMode: mode,
      home: ResQsenseShell(repository: _repository, themeMode: _themeMode),
    ),
  );
}
