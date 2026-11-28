/// Wraparound-safe uint16 sequence check. Duplicates and older values are stale.
bool shouldAcceptSequence(int incoming, int? lastAccepted) {
  if (lastAccepted == null) {
    return true;
  }
  final delta = (incoming - lastAccepted) % 65536;
  return delta > 0 && delta < 32768;
}
