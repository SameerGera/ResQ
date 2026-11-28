import '../core/protocol/ble_uuids.dart';

String _uuidHex(String value) {
  return value.toLowerCase().replaceAll(RegExp(r'[^0-9a-f]'), '');
}

bool advertisesCanonicalService(Iterable<String> advertisedServiceUuids) {
  final canonical = _uuidHex(BleUuids.service);
  for (final uuid in advertisedServiceUuids) {
    if (_uuidHex(uuid) == canonical) {
      return true;
    }
  }
  return false;
}

/// Pure advertisement matching. Not GATT validation or authentication.
bool isResqsenseCandidate({
  required String advertisedName,
  required Iterable<String> advertisedServiceUuids,
}) {
  if (advertisesCanonicalService(advertisedServiceUuids)) {
    return true;
  }
  return advertisedName == BleUuids.advertisedDeviceName;
}
