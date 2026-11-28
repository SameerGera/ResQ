import 'package:wakelock_plus/wakelock_plus.dart';

/// Foreground-only wake lock. Enable only while monitoring a READY session.
final class MonitoringService {
  int _generation = 0;
  bool _desired = false;

  bool get isDesired => _desired;

  Future<void> setDesired(bool desired) async {
    if (_desired == desired) {
      return;
    }
    _desired = desired;
    final generation = ++_generation;
    if (desired) {
      await WakelockPlus.enable();
      if (generation != _generation || !_desired) {
        await WakelockPlus.disable();
      }
      return;
    }
    await WakelockPlus.disable();
  }

  Future<void> dispose() async {
    _desired = false;
    _generation++;
    await WakelockPlus.disable();
  }
}
