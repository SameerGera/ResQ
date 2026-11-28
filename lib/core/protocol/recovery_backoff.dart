/// Exponential retry delays: 1s, 2s, 4s, 8s, cap 10s.
final class RecoveryBackoff {
  RecoveryBackoff();

  static const delaysMs = [1000, 2000, 4000, 8000, 10000];

  int _index = 0;

  Duration get current => Duration(milliseconds: delaysMs[_index]);

  Duration nextFailure() {
    final delay = current;
    if (_index < delaysMs.length - 1) {
      _index++;
    }
    return delay;
  }

  void reset() {
    _index = 0;
  }
}
