import 'dart:io';

/// Exponential retry delays: 1s, 2s, 4s, 8s, cap 10s.
final class RecoveryBackoff {
  RecoveryBackoff();

  static const delaysMs = [1000, 2000, 4000, 8000, 10000];
  static const maxRetryAfter = Duration(minutes: 5);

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

  static Duration? retryAfter(String? header, DateTime now) {
    if (header == null) return null;
    final value = header.trim();
    final Duration delay;
    if (RegExp(r'^[0-9]+$').hasMatch(value)) {
      final seconds = int.tryParse(value);
      if (seconds == null || seconds > maxRetryAfter.inSeconds) {
        return maxRetryAfter;
      }
      delay = Duration(seconds: seconds);
    } else {
      try {
        delay = HttpDate.parse(value).difference(now);
      } on HttpException {
        return null;
      }
    }
    if (delay.isNegative) return Duration.zero;
    return delay > maxRetryAfter ? maxRetryAfter : delay;
  }
}
