import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

enum PermissionOutcome {
  granted,
  denied,
  permanentlyDenied,
  restricted,
  unavailable,
}

/// Runtime Android BLE permission checks. Does not infer SDK from targetSdk.
final class PermissionService {
  PermissionService({DeviceInfoPlugin? deviceInfo})
    : _deviceInfo = deviceInfo ?? DeviceInfoPlugin();

  final DeviceInfoPlugin _deviceInfo;

  Future<int?> androidSdkInt() async {
    if (!Platform.isAndroid) {
      return null;
    }
    final info = await _deviceInfo.androidInfo;
    return info.version.sdkInt;
  }

  Future<List<Permission>> requiredPermissions() async {
    final sdk = await androidSdkInt();
    if (sdk == null) {
      return const [];
    }
    if (sdk >= 31) {
      return const [Permission.bluetoothScan, Permission.bluetoothConnect];
    }
    return const [Permission.locationWhenInUse];
  }

  Future<PermissionOutcome> checkScanPermissions() async {
    if (!Platform.isAndroid) {
      return PermissionOutcome.unavailable;
    }
    final permissions = await requiredPermissions();
    if (permissions.isEmpty) {
      return PermissionOutcome.unavailable;
    }
    return _combine(await Future.wait(permissions.map((p) => p.status)));
  }

  /// Request only from a user-initiated scan action.
  Future<PermissionOutcome> requestScanPermissions() async {
    if (!Platform.isAndroid) {
      return PermissionOutcome.unavailable;
    }
    final permissions = await requiredPermissions();
    if (permissions.isEmpty) {
      return PermissionOutcome.unavailable;
    }
    final results = await permissions.request();
    return _combine(results.values);
  }

  Future<bool> openSettings() => openAppSettings();

  PermissionOutcome _combine(Iterable<PermissionStatus> statuses) {
    var allGranted = true;
    var anyPermanent = false;
    var anyRestricted = false;
    for (final status in statuses) {
      if (status.isGranted || status.isLimited) {
        continue;
      }
      allGranted = false;
      if (status.isPermanentlyDenied) {
        anyPermanent = true;
      } else if (status.isRestricted) {
        anyRestricted = true;
      }
    }
    if (allGranted) {
      return PermissionOutcome.granted;
    }
    if (anyPermanent) {
      return PermissionOutcome.permanentlyDenied;
    }
    if (anyRestricted) {
      return PermissionOutcome.restricted;
    }
    return PermissionOutcome.denied;
  }
}
