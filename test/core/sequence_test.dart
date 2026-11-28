import 'package:flutter_test/flutter_test.dart';
import 'package:resqsense/core/protocol/sequence.dart';

void main() {
  test('accepts the first sequence', () {
    expect(shouldAcceptSequence(0, null), isTrue);
  });

  test('rejects duplicates', () {
    expect(shouldAcceptSequence(4, 4), isFalse);
  });

  test('accepts forward sequences', () {
    expect(shouldAcceptSequence(5, 4), isTrue);
  });

  test('rejects older sequences', () {
    expect(shouldAcceptSequence(3, 4), isFalse);
  });

  test('accepts wraparound from 65535 to 0', () {
    expect(shouldAcceptSequence(0, 65535), isTrue);
  });

  test('rejects wraparound-old values after a wrap', () {
    expect(shouldAcceptSequence(65534, 1), isFalse);
  });
}
