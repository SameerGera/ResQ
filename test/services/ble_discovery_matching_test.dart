import 'package:flutter_test/flutter_test.dart';
import 'package:resqsense/core/protocol/ble_uuids.dart';
import 'package:resqsense/services/ble_discovery_matching.dart';

void main() {
  test('canonical service UUID is a candidate', () {
    expect(
      isResqsenseCandidate(
        advertisedName: '',
        advertisedServiceUuids: [BleUuids.service],
      ),
      isTrue,
    );
    expect(
      advertisesCanonicalService([BleUuids.service.toUpperCase()]),
      isTrue,
    );
  });

  test('exact advertised name is a candidate without service UUID', () {
    expect(
      isResqsenseCandidate(
        advertisedName: BleUuids.advertisedDeviceName,
        advertisedServiceUuids: const [],
      ),
      isTrue,
    );
    expect(advertisesCanonicalService(const []), isFalse);
  });

  test('unrelated advertisements are not candidates', () {
    expect(
      isResqsenseCandidate(
        advertisedName: 'Other-Device',
        advertisedServiceUuids: const ['0000180f-0000-1000-8000-00805f9b34fb'],
      ),
      isFalse,
    );
  });

  test('name prefix is not treated as an exact match', () {
    expect(
      isResqsenseCandidate(
        advertisedName: 'ResQsense-01-extra',
        advertisedServiceUuids: const [],
      ),
      isFalse,
    );
  });
}
