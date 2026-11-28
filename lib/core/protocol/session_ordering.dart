import 'sequence.dart';

enum SequenceDecision { accepted, duplicate, obsolete, bootReset }

/// Boot-scoped uint16 sequence tracking. Timeout is not a reboot.
final class SessionOrdering {
  int? _last;
  String? _boot;

  int? get lastAccepted => _last;
  String? get boot => _boot;

  SequenceDecision accept({required String bootId, required int sequence}) {
    final seq = sequence % 65536;
    if (_boot != bootId) {
      _boot = bootId;
      _last = seq;
      return SequenceDecision.bootReset;
    }
    if (!shouldAcceptSequence(seq, _last)) {
      if (_last != null && seq == _last) {
        return SequenceDecision.duplicate;
      }
      return SequenceDecision.obsolete;
    }
    _last = seq;
    return SequenceDecision.accepted;
  }

  void reset() {
    _last = null;
    _boot = null;
  }
}

/// Rejects late work from cancelled sessions.
final class SessionGeneration {
  int _generation = 0;
  bool _active = false;

  int get generation => _generation;
  bool get isActive => _active;

  int begin() {
    _generation++;
    _active = true;
    return _generation;
  }

  int cancel() {
    _active = false;
    _generation++;
    return _generation;
  }

  bool accepts(int generation) => _active && generation == _generation;
}
