import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';

final class AlarmOutput {
  const AlarmOutput({this.audioError, this.vibrationError});

  final String? audioError;
  final String? vibrationError;
}

/// Single application-level alarm owner. Do not construct from widgets.
final class AlarmService {
  AlarmService({AudioPlayer? player}) : _player = player ?? AudioPlayer();

  static const assetPath = 'audio/detection_alarm.wav';

  final AudioPlayer _player;
  int _token = 0;
  bool _disposed = false;
  bool _outputsAllowed = false;

  void setOutputsAllowed(bool allowed) {
    _outputsAllowed = allowed;
    if (!allowed) {
      unawaitedStop();
    }
  }

  void unawaitedStop() {
    _token++;
    _player.stop();
    Vibration.cancel();
  }

  Future<void> stop() async {
    _token++;
    try {
      await _player.stop();
    } catch (_) {}
    try {
      await Vibration.cancel();
    } catch (_) {}
  }

  Future<AlarmOutput> playDetectionAlert() async {
    final token = ++_token;
    String? audioError;
    String? vibrationError;
    try {
      await _player.stop();
    } catch (_) {}
    try {
      await Vibration.cancel();
    } catch (_) {}

    if (!_outputsAllowed || _disposed || token != _token) {
      return const AlarmOutput();
    }
    try {
      await _player.play(AssetSource(assetPath));
    } catch (error) {
      audioError = error.toString();
    }
    if (!_outputsAllowed || _disposed || token != _token) {
      try {
        await _player.stop();
      } catch (_) {}
      return AlarmOutput(audioError: audioError);
    }
    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator == true) {
        await Vibration.vibrate(duration: 400);
      }
    } catch (error) {
      vibrationError = error.toString();
    }
    return AlarmOutput(audioError: audioError, vibrationError: vibrationError);
  }

  Future<void> dispose() async {
    _disposed = true;
    _outputsAllowed = false;
    _token++;
    try {
      await _player.stop();
      await _player.dispose();
    } catch (_) {}
    try {
      await Vibration.cancel();
    } catch (_) {}
  }
}
