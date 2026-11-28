import 'package:flutter/foundation.dart';

/// Advertised BLE candidate. Identifier is the plugin id, not a verified identity.
@immutable
final class RescueDevice {
  const RescueDevice({
    required this.id,
    required this.advertisedName,
    required this.rssiDbm,
    required this.advertisesCanonicalService,
    required this.lastObserved,
  });

  final String id;
  final String advertisedName;
  final int rssiDbm;
  final bool advertisesCanonicalService;
  final DateTime lastObserved;
}
