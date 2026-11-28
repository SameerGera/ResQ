import 'sequence.dart';

enum SequenceDecision { accepted, duplicate, obsolete, bootReset }

/// Boot-scoped uint16 sequence tracking. Timeout is not a reboot.
final class SessionOrdering {
  int? _last;
  String? _boot;
  final Set<String> _retiredBoots = {};
  static const _retiredBootLimit = 32;

  int? get lastAccepted => _last;
  String? get boot => _boot;

  SequenceDecision accept({required String bootId, required int sequence}) {
    final seq = sequence;
    if (_boot != bootId) {
      if (_retiredBoots.contains(bootId)) {
        return SequenceDecision.obsolete;
      }
      if (_boot case final oldBoot?) {
        _retiredBoots.add(oldBoot);
        if (_retiredBoots.length > _retiredBootLimit) {
          _retiredBoots.remove(_retiredBoots.first);
        }
      }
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
