import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resqsense/services/alarm_service.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const vibration = MethodChannel('vibration');

  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(vibration, null);
  });

  test(
    'stopping a preparing alert prevents the old audio from resuming',
    () async {
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        vibration,
        (_) async => null,
      );
      final player = _Player();
      final service = AlarmService(player: player)..setOutputsAllowed(true);
      final first = service.playDetectionAlert();
      await player.preparing.future;
      final stopped = service.stop();
      final next = service.playDetectionAlert();
      player.ready.complete();
      await Future.wait([first, stopped, next]);
      expect(player.resumeCalls, 1);
      await service.dispose();
    },
  );

  test('vibration failure does not interrupt audio playback', () async {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(vibration, (
      _,
    ) async {
      throw PlatformException(code: 'vibration-failed');
    });
    final player = _Player()..ready.complete();
    final service = AlarmService(player: player)..setOutputsAllowed(true);
    final output = await service.playDetectionAlert();
    expect(output.vibrationError, isNotNull);
    expect(output.audioError, isNull);
    expect(player.resumeCalls, 1);
    await service.dispose();
  });

  test('audio failure still runs the vibration output path', () async {
    final methods = <String>[];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(vibration, (
      call,
    ) async {
      methods.add(call.method);
      return null;
    });
    final player = _Player();
    final service = AlarmService(player: player)..setOutputsAllowed(true);
    final play = service.playDetectionAlert();
    await player.preparing.future;
    player.ready.completeError(StateError('audio failure'));
    final output = await play;
    expect(output.audioError, isNotNull);
    expect(output.vibrationError, isNull);
    expect(methods, contains('cancel'));
    await service.dispose();
  });
}

final class _Player implements AudioPlayer {
  final preparing = Completer<void>();
  final ready = Completer<void>();
  int resumeCalls = 0;

  @override
  Future<void> setSource(Source source) {
    if (!preparing.isCompleted) preparing.complete();
    return ready.future;
  }

  @override
  Future<void> resume() async {
    resumeCalls++;
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
