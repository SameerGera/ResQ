import 'dart:async';

import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

import '../data/models/rescue_device.dart';
import 'ble_discovery_matching.dart';
import 'permission_service.dart';

enum DiscoveryPhase {
  idle,
  requestingPermissions,
  permissionDenied,
  permissionPermanentlyDenied,
  bluetoothOff,
  bluetoothUnavailable,
  scanning,
  scanComplete,
  error,
}

final class DiscoverySnapshot {
  const DiscoverySnapshot({
    required this.phase,
    required this.permission,
    required this.bleStatus,
    required this.candidates,
    this.errorMessage,
  });

  final DiscoveryPhase phase;
  final PermissionOutcome permission;
  final BleStatus bleStatus;
  final List<RescueDevice> candidates;
  final String? errorMessage;

  bool get scanInProgress => phase == DiscoveryPhase.scanning;

  DiscoverySnapshot copyWith({
    DiscoveryPhase? phase,
    PermissionOutcome? permission,
    BleStatus? bleStatus,
    List<RescueDevice>? candidates,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DiscoverySnapshot(
      phase: phase ?? this.phase,
      permission: permission ?? this.permission,
      bleStatus: bleStatus ?? this.bleStatus,
      candidates: candidates ?? this.candidates,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Single application-level owner of [FlutterReactiveBle] and scan lifecycle.
final class BleDiscoveryService {
  BleDiscoveryService({
    FlutterReactiveBle? ble,
    PermissionService? permissionService,
    this.scanTimeout = const Duration(seconds: 10),
  }) : ble = ble ?? FlutterReactiveBle(),
       _permissions = permissionService ?? PermissionService();

  /// Shared plugin instance for a future connection manager. Do not construct
  /// a second [FlutterReactiveBle] elsewhere.
  final FlutterReactiveBle ble;
  final PermissionService _permissions;
  final Duration scanTimeout;

  final _controller = StreamController<DiscoverySnapshot>.broadcast();
  final Map<String, RescueDevice> _devices = {};

  StreamSubscription<DiscoveredDevice>? _scanSub;
  StreamSubscription<BleStatus>? _statusSub;
  Timer? _timeout;
  int _session = 0;
  bool _disposed = false;
  bool _foreground = true;

  DiscoverySnapshot _snapshot = const DiscoverySnapshot(
    phase: DiscoveryPhase.idle,
    permission: PermissionOutcome.unavailable,
    bleStatus: BleStatus.unknown,
    candidates: [],
  );

  Stream<DiscoverySnapshot> get snapshots => _controller.stream;
  DiscoverySnapshot get snapshot => _snapshot;

  void start() {
    if (_disposed || _statusSub != null) {
      return;
    }
    _statusSub = ble.statusStream.listen(
      _onBleStatus,
      onError: (Object error, StackTrace stackTrace) {
        _emit(
          _snapshot.copyWith(
            phase: DiscoveryPhase.error,
            errorMessage: error.toString(),
          ),
        );
      },
    );
  }

  Future<void> startScan() async {
    if (_disposed) {
      return;
    }
    await _cancelScanResources();
    if (!_foreground) {
      _emit(
        _snapshot.copyWith(
          phase: DiscoveryPhase.idle,
          errorMessage: 'Scanning is available in the foreground only.',
        ),
      );
      return;
    }

    _devices.clear();
    _emit(
      _snapshot.copyWith(
        phase: DiscoveryPhase.requestingPermissions,
        candidates: const [],
        clearError: true,
      ),
    );

    var permission = await _permissions.checkScanPermissions();
    if (permission != PermissionOutcome.granted) {
      permission = await _permissions.requestScanPermissions();
    }
    if (_disposed) {
      return;
    }

    if (permission != PermissionOutcome.granted) {
      _emit(
        _snapshot.copyWith(
          phase: _phaseForPermission(permission),
          permission: permission,
          candidates: const [],
        ),
      );
      return;
    }

    final status = ble.status;
    if (status != BleStatus.ready) {
      _emit(
        _snapshot.copyWith(
          phase: _phaseForBle(status),
          permission: permission,
          bleStatus: status,
          candidates: const [],
          errorMessage: _messageForBle(status),
        ),
      );
      return;
    }

    final session = ++_session;
    _emit(
      _snapshot.copyWith(
        phase: DiscoveryPhase.scanning,
        permission: permission,
        bleStatus: status,
        candidates: const [],
        clearError: true,
      ),
    );

    _timeout = Timer(scanTimeout, () {
      if (session != _session) {
        return;
      }
      unawaited(_completeScan(session));
    });

    _scanSub = ble
        .scanForDevices(withServices: const [], scanMode: ScanMode.lowLatency)
        .listen(
          (device) => _onDevice(session, device),
          onError: (Object error, StackTrace stackTrace) {
            if (session != _session || _disposed) {
              return;
            }
            unawaited(_failScan(session, error.toString()));
          },
        );
  }

  Future<void> stopScan() async {
    if (_disposed) {
      return;
    }
    final session = _session;
    await _cancelScanResources();
    if (_snapshot.phase == DiscoveryPhase.scanning) {
      _emit(
        _snapshot.copyWith(
          phase: DiscoveryPhase.idle,
          candidates: _sortedCandidates(),
          clearError: true,
        ),
      );
    }
    _session = session + 1;
  }

  void setForeground(bool foreground) {
    _foreground = foreground;
    if (!foreground && _snapshot.scanInProgress) {
      unawaited(stopScan());
    }
  }

  Future<void> refreshReadiness() async {
    if (_disposed) {
      return;
    }
    final permission = await _permissions.checkScanPermissions();
    if (_disposed || _snapshot.scanInProgress) {
      return;
    }
    _emit(
      _snapshot.copyWith(
        permission: permission,
        bleStatus: ble.status,
        phase: permission != PermissionOutcome.granted
            ? _phaseForPermission(permission)
            : _phaseForBle(ble.status, idleWhenReady: true),
        clearError: true,
      ),
    );
  }

  Future<bool> openSettings() => _permissions.openSettings();

  Future<void> dispose() async {
    _disposed = true;
    _session++;
    await _cancelScanResources();
    await _statusSub?.cancel();
    _statusSub = null;
    await _controller.close();
  }

  void _onBleStatus(BleStatus status) {
    if (_disposed) {
      return;
    }
    if (_snapshot.scanInProgress && status != BleStatus.ready) {
      unawaited(
        _failScan(
          _session,
          _messageForBle(status) ?? 'Bluetooth is not ready.',
          phase: _phaseForBle(status),
        ),
      );
      return;
    }
    if (_snapshot.scanInProgress) {
      _emit(_snapshot.copyWith(bleStatus: status));
      return;
    }
    if (status == BleStatus.ready &&
        _snapshot.phase == DiscoveryPhase.scanComplete) {
      _emit(_snapshot.copyWith(bleStatus: status));
      return;
    }
    _emit(
      _snapshot.copyWith(
        bleStatus: status,
        phase: _snapshot.permission != PermissionOutcome.granted
            ? _phaseForPermission(_snapshot.permission)
            : _phaseForBle(status, idleWhenReady: true),
      ),
    );
  }

  void _onDevice(int session, DiscoveredDevice device) {
    if (session != _session || _disposed) {
      return;
    }
    final uuids = device.serviceUuids.map((uuid) => uuid.toString());
    if (!isResqsenseCandidate(
      advertisedName: device.name,
      advertisedServiceUuids: uuids,
    )) {
      return;
    }
    _devices[device.id] = RescueDevice(
      id: device.id,
      advertisedName: device.name,
      rssiDbm: device.rssi,
      advertisesCanonicalService: advertisesCanonicalService(uuids),
      lastObserved: DateTime.now(),
    );
    _emit(_snapshot.copyWith(candidates: _sortedCandidates()));
  }

  Future<void> _completeScan(int session) async {
    if (session != _session || _disposed) {
      return;
    }
    await _cancelScanResources();
    _emit(
      _snapshot.copyWith(
        phase: DiscoveryPhase.scanComplete,
        candidates: _sortedCandidates(),
        clearError: true,
      ),
    );
  }

  Future<void> _failScan(
    int session,
    String message, {
    DiscoveryPhase phase = DiscoveryPhase.error,
  }) async {
    if (session != _session || _disposed) {
      return;
    }
    await _cancelScanResources();
    _session = session + 1;
    _emit(
      _snapshot.copyWith(
        phase: phase,
        errorMessage: message,
        candidates: _sortedCandidates(),
      ),
    );
  }

  Future<void> _cancelScanResources() async {
    _timeout?.cancel();
    _timeout = null;
    await _scanSub?.cancel();
    _scanSub = null;
  }

  List<RescueDevice> _sortedCandidates() {
    final list = _devices.values.toList()
      ..sort((a, b) {
        if (a.advertisesCanonicalService != b.advertisesCanonicalService) {
          return a.advertisesCanonicalService ? -1 : 1;
        }
        return b.rssiDbm.compareTo(a.rssiDbm);
      });
    return List.unmodifiable(list);
  }

  void _emit(DiscoverySnapshot snapshot) {
    if (_disposed) {
      return;
    }
    _snapshot = snapshot;
    if (!_controller.isClosed) {
      _controller.add(snapshot);
    }
  }

  DiscoveryPhase _phaseForPermission(PermissionOutcome permission) {
    switch (permission) {
      case PermissionOutcome.granted:
        return DiscoveryPhase.idle;
      case PermissionOutcome.permanentlyDenied:
        return DiscoveryPhase.permissionPermanentlyDenied;
      case PermissionOutcome.restricted:
      case PermissionOutcome.unavailable:
        return DiscoveryPhase.permissionDenied;
      case PermissionOutcome.denied:
        return DiscoveryPhase.permissionDenied;
    }
  }

  DiscoveryPhase _phaseForBle(BleStatus status, {bool idleWhenReady = false}) {
    switch (status) {
      case BleStatus.ready:
        return idleWhenReady ? DiscoveryPhase.idle : DiscoveryPhase.scanning;
      case BleStatus.poweredOff:
        return DiscoveryPhase.bluetoothOff;
      case BleStatus.unsupported:
      case BleStatus.unknown:
        return DiscoveryPhase.bluetoothUnavailable;
      case BleStatus.unauthorized:
        return DiscoveryPhase.permissionDenied;
      case BleStatus.locationServicesDisabled:
        return DiscoveryPhase.error;
    }
  }

  String? _messageForBle(BleStatus status) {
    switch (status) {
      case BleStatus.ready:
        return null;
      case BleStatus.poweredOff:
        return 'Bluetooth is turned off.';
      case BleStatus.unsupported:
        return 'Bluetooth Low Energy is unsupported on this device.';
      case BleStatus.unauthorized:
        return 'Bluetooth use is unauthorized.';
      case BleStatus.locationServicesDisabled:
        return 'Location services are required for Bluetooth scanning on this Android version.';
      case BleStatus.unknown:
        return 'Bluetooth status is unavailable.';
    }
  }
}
