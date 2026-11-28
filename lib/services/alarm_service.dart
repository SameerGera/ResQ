import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';

final class AlarmOutput {
  const AlarmOutput({this.audioError, this.vibrationError});

  final String? audioError;
  final String? vibrationError;
}

/// Single application-level alarm owner. Do not construct from widgets.
final class AlarmService {
  AlarmService({AudioPlayer? player}) : _player = player;

  static const assetPath = 'audio/detection_alarm.wav';

  AudioPlayer? _player;
  Future<String?> _audio = Future.value();
  Future<String?> _vibration = Future.value();
  int _token = 0;
  bool _disposed = false;
  bool _outputsAllowed = false;

  void setOutputsAllowed(bool allowed) {
    if (_disposed || _outputsAllowed == allowed) return;
    _outputsAllowed = allowed;
    if (!allowed) unawaited(stop());
  }

  Future<void> stop() async {
    _token++;
    await _stopOutputs();
  }

  Future<void> _stopOutputs() async {
    _audio = _audio.then((_) async {
      final player = _player;
      if (player == null) return null;
      return _attempt(player.stop, 'audio stop failed');
    });
    _vibration = _vibration.then(
      (_) => _attempt(Vibration.cancel, 'vibration cancel failed'),
    );
    await Future.wait([_audio, _vibration]);
  }

  Future<AlarmOutput> playDetectionAlert() async {
    if (!_outputsAllowed || _disposed) return const AlarmOutput();
    final token = ++_token;
    final audio = _audio = _audio.then(
      (_) => _attempt(() async {
        if (!_allowed(token)) return;
        final player = _player ??= AudioPlayer();
        await player.stop();
        if (!_allowed(token)) return;
        await player.setSource(AssetSource(assetPath));
        if (_allowed(token)) await player.resume();
      }, 'audio playback failed'),
    );
    final vibration = _vibration = _vibration.then(
      (_) => _attempt(() async {
        if (!_allowed(token)) return;
        await Vibration.cancel();
        if (!_allowed(token)) return;
        final supported = await Vibration.hasVibrator();
        if (supported && _allowed(token))
          await Vibration.vibrate(duration: 400);
      }, 'vibration failed'),
    );

    final errors = await Future.wait([audio, vibration]);
    return AlarmOutput(audioError: errors[0], vibrationError: errors[1]);
  }

  bool _allowed(int token) => _outputsAllowed && !_disposed && token == _token;

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _outputsAllowed = false;
    await stop();
    final player = _player;
    if (player != null) await _attempt(player.dispose, 'audio disposal failed');
  }

  static Future<String?> _attempt(
    Future<void> Function() operation,
    String failure,
  ) async {
    try {
      await operation();
      return null;
    } catch (_) {
      return failure;
    }
  }
}
