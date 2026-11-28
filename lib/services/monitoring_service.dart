import 'package:wakelock_plus/wakelock_plus.dart';

/// Serialize native changes so an older enable cannot undo a newer disable.
final class MonitoringService {
  Future<void> _changes = Future.value();
  bool _desired = false;
  bool? _applied = false;

  bool get isDesired => _desired;

  Future<void> setDesired(bool desired) {
    if (_desired == desired) return _changes;
    _desired = desired;
    _changes = _changes.then((_) async {
      if (_applied == _desired) return;
      final target = _desired;
      try {
        await WakelockPlus.toggle(enable: target);
        _applied = target;
      } catch (_) {
        // A plugin failure must not interrupt monitoring or alarm processing.
        _applied = null;
      }
    });
    return _changes;
  }

  Future<void> dispose() async {
    await setDesired(false);
    if (_applied != false) {
      try {
        await WakelockPlus.disable();
        _applied = false;
      } catch (_) {
        // The plugin may already have detached from its activity.
      }
    }
  }
}
