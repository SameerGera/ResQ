import 'dart:async';

import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

import '../core/protocol/ble_uuids.dart';
import '../core/protocol/packet_decoder.dart';
import '../core/protocol/protocol_constants.dart';
import '../core/protocol/sequence.dart';
import '../data/models/sensor_packets.dart';
import 'ble_discovery_service.dart';
import 'permission_service.dart';

enum BleLinkPhase {
  disconnected,
  connecting,
  validatingGatt,
  initializingTelemetry,
  ready,
  disconnecting,
  error,
}

final class BleLinkUpdate {
  const BleLinkUpdate({
    required this.generation,
    required this.phase,
    this.deviceInfo,
    this.radar,
    this.vitals,
    this.deviceStatus,
    this.decodeRejected = false,
    this.fromSnapshot = false,
    this.errorMessage,
  });

  final int generation;
  final BleLinkPhase phase;
  final DeviceInfoPacket? deviceInfo;
  final RadarPacket? radar;
  final VitalPacket? vitals;
  final DeviceStatusPacket? deviceStatus;
  final bool decodeRejected;
  final bool fromSnapshot;
  final String? errorMessage;
}

/// Connection, GATT validation, and telemetry subscriptions. Shares [ble]
/// with [BleDiscoveryService]. Do not construct another [FlutterReactiveBle].
final class BleConnectionService {
  BleConnectionService({
    required this.ble,
    required this.permissions,
    required this.discovery,
    this.decoder = const PacketDecoder(),
    this.connectionTimeout = const Duration(seconds: 10),
    this.initializationTimeout = const Duration(seconds: 10),
  });

  final FlutterReactiveBle ble;
  final PermissionService permissions;
  final BleDiscoveryService discovery;
  final PacketDecoder decoder;
  final Duration connectionTimeout;
  final Duration initializationTimeout;

  final _updates = StreamController<BleLinkUpdate>.broadcast();
  Stream<BleLinkUpdate> get updates => _updates.stream;

  StreamSubscription<ConnectionStateUpdate>? _connectionSub;
  StreamSubscription<List<int>>? _radarSub;
  StreamSubscription<List<int>>? _vitalSub;
  StreamSubscription<List<int>>? _statusSub;
  StreamSubscription<BleStatus>? _bleStatusSub;

  int _generation = 0;
  bool _disposed = false;
  Future<void> _tail = Future<void>.value();
  String? _deviceId;
  DeviceInfoPacket? _deviceInfo;
  int? _radarSeq;
  int? _vitalSeq;
  int? _statusSeq;
  bool _ready = false;

  int get generation => _generation;

  void start() {
    _bleStatusSub ??= ble.statusStream.listen((status) {
      if (_disposed) {
        return;
      }
      if (status == BleStatus.poweredOff ||
          status == BleStatus.unauthorized ||
          status == BleStatus.unsupported) {
        unawaited(disconnect(error: _bleError(status)));
      }
    });
  }

  Future<void> connect(String deviceId) {
    return _exclusive(() async {
      if (_disposed) {
        return;
      }
      if (deviceId.isEmpty) {
        _emit(
          BleLinkUpdate(
            generation: _generation,
            phase: BleLinkPhase.error,
            errorMessage: 'No device identifier selected.',
          ),
        );
        return;
      }
      final permission = await permissions.checkScanPermissions();
      if (permission != PermissionOutcome.granted) {
        _emit(
          BleLinkUpdate(
            generation: _generation,
            phase: BleLinkPhase.error,
            errorMessage: 'Bluetooth permissions are not granted.',
          ),
        );
        return;
      }
      if (ble.status != BleStatus.ready) {
        _emit(
          BleLinkUpdate(
            generation: _generation,
            phase: BleLinkPhase.error,
            errorMessage: _bleError(ble.status),
          ),
        );
        return;
      }
      await discovery.stopScan();
      if (_deviceId != null) {
        await _tearDown(disconnecting: true);
      }
      final generation = ++_generation;
      _deviceId = deviceId;
      _deviceInfo = null;
      _radarSeq = null;
      _vitalSeq = null;
      _statusSeq = null;
      _ready = false;
      _emit(
        BleLinkUpdate(generation: generation, phase: BleLinkPhase.connecting),
      );

      final serviceUuid = Uuid.parse(BleUuids.service);
      final characteristicMap = <Uuid, List<Uuid>>{
        serviceUuid: [
          Uuid.parse(BleUuids.deviceInfo),
          Uuid.parse(BleUuids.radarData),
          Uuid.parse(BleUuids.vitalData),
          Uuid.parse(BleUuids.deviceStatus),
          Uuid.parse(BleUuids.control),
        ],
      };

      final connected = Completer<void>();
      _connectionSub = ble
          .connectToDevice(
            id: deviceId,
            servicesWithCharacteristicsToDiscover: characteristicMap,
            connectionTimeout: connectionTimeout,
          )
          .listen(
            (update) {
              if (generation != _generation || _disposed) {
                return;
              }
              if (update.connectionState == DeviceConnectionState.connected) {
                if (!connected.isCompleted) {
                  connected.complete();
                }
              } else if (update.connectionState ==
                  DeviceConnectionState.disconnected) {
                if (!connected.isCompleted) {
                  connected.completeError(
                    update.failure?.message ?? 'Connection closed.',
                  );
                } else if (_ready || _deviceId != null) {
                  unawaited(_fail(generation, 'BLE link disconnected.'));
                }
              }
            },
            onError: (Object error, StackTrace stackTrace) {
              if (generation != _generation || _disposed) {
                return;
              }
              if (!connected.isCompleted) {
                connected.completeError(error);
              } else {
                unawaited(_fail(generation, error.toString()));
              }
            },
          );

      try {
        await connected.future.timeout(connectionTimeout);
        if (generation != _generation || _disposed) {
          return;
        }
        await _initialize(generation, deviceId);
      } on TimeoutException {
        await _fail(generation, 'Connection timed out.');
      } catch (error) {
        await _fail(generation, error.toString());
      }
    });
  }

  Future<void> cancelConnect() => disconnect();

  Future<void> disconnect({String? error}) {
    return _exclusive(() async {
      if (_disposed) {
        return;
      }
      await _tearDown(disconnecting: error == null, error: error);
    });
  }

  Future<void> dispose() async {
    _disposed = true;
    _generation++;
    await _cancelSubscriptions();
    await _connectionSub?.cancel();
    _connectionSub = null;
    await _bleStatusSub?.cancel();
    _bleStatusSub = null;
    await _updates.close();
  }

  Future<void> _initialize(int generation, String deviceId) async {
    _emit(
      BleLinkUpdate(generation: generation, phase: BleLinkPhase.validatingGatt),
    );
    await ble.discoverAllServices(deviceId).timeout(initializationTimeout);
    if (generation != _generation || _disposed) {
      return;
    }
    final services = await ble
        .getDiscoveredServices(deviceId)
        .timeout(initializationTimeout);
    if (generation != _generation || _disposed) {
      return;
    }
    final serviceUuid = Uuid.parse(BleUuids.service);
    Service? service;
    for (final candidate in services) {
      if (candidate.id == serviceUuid) {
        service = candidate;
        break;
      }
    }
    if (service == null) {
      await _fail(generation, 'Canonical ResQsense GATT service not found.');
      return;
    }

    _require(service, BleUuids.deviceInfo, readable: true);
    _require(service, BleUuids.radarData, readable: true, notifiable: true);
    _require(service, BleUuids.vitalData, readable: true, notifiable: true);
    _require(service, BleUuids.deviceStatus, readable: true, notifiable: true);
    _require(service, BleUuids.control, writableWithResponse: true);

    final infoBytes = await ble
        .readCharacteristic(_qualified(deviceId, BleUuids.deviceInfo))
        .timeout(initializationTimeout);
    if (generation != _generation || _disposed) {
      return;
    }
    final infoResult = decoder.decodeDeviceInfo(infoBytes);
    if (infoResult is! PacketDecodeSuccess<DeviceInfoPacket>) {
      final failure = infoResult as PacketDecodeFailure<DeviceInfoPacket>;
      await _fail(generation, 'DEVICE_INFO rejected: ${failure.error.message}');
      return;
    }
    final info = infoResult.value;
    if (info.header.protocolVersion != ProtocolConstants.version) {
      await _fail(
        generation,
        'Unsupported protocol version ${info.header.protocolVersion}.',
      );
      return;
    }
    _deviceInfo = info;
    _emit(
      BleLinkUpdate(
        generation: generation,
        phase: BleLinkPhase.initializingTelemetry,
        deviceInfo: info,
      ),
    );

    _radarSub = ble
        .subscribeToCharacteristic(_qualified(deviceId, BleUuids.radarData))
        .listen(
          (bytes) => _onRadar(generation, bytes),
          onError: (Object error, StackTrace stackTrace) {
            unawaited(_fail(generation, error.toString()));
          },
        );
    _vitalSub = ble
        .subscribeToCharacteristic(_qualified(deviceId, BleUuids.vitalData))
        .listen(
          (bytes) => _onVital(generation, bytes),
          onError: (Object error, StackTrace stackTrace) {
            unawaited(_fail(generation, error.toString()));
          },
        );
    _statusSub = ble
        .subscribeToCharacteristic(_qualified(deviceId, BleUuids.deviceStatus))
        .listen(
          (bytes) => _onStatus(generation, bytes),
          onError: (Object error, StackTrace stackTrace) {
            unawaited(_fail(generation, error.toString()));
          },
        );

    DeviceStatusPacket? statusPacket;
    try {
      final statusBytes = await ble
          .readCharacteristic(_qualified(deviceId, BleUuids.deviceStatus))
          .timeout(initializationTimeout);
      if (generation != _generation || _disposed) {
        return;
      }
      final parsed = _acceptStatus(generation, statusBytes);
      if (parsed.identityMismatch || parsed.packet == null) {
        await _fail(
          generation,
          'DEVICE_STATUS identity could not be established.',
        );
        return;
      }
      statusPacket = parsed.packet;
    } catch (error) {
      await _fail(generation, 'DEVICE_STATUS read failed: $error');
      return;
    }

    try {
      final radarBytes = await ble
          .readCharacteristic(_qualified(deviceId, BleUuids.radarData))
          .timeout(initializationTimeout);
      if (generation == _generation && !_disposed) {
        _acceptRadar(generation, radarBytes, fromSnapshot: true);
      }
    } catch (_) {
      // Snapshot optional if notifications already provide data.
    }
    try {
      final vitalBytes = await ble
          .readCharacteristic(_qualified(deviceId, BleUuids.vitalData))
          .timeout(initializationTimeout);
      if (generation == _generation && !_disposed) {
        _acceptVital(generation, vitalBytes);
      }
    } catch (_) {
      // Snapshot optional if notifications already provide data.
    }

    if (generation != _generation || _disposed) {
      return;
    }
    _ready = true;
    _emit(
      BleLinkUpdate(
        generation: generation,
        phase: BleLinkPhase.ready,
        deviceInfo: info,
        deviceStatus: statusPacket,
      ),
    );
  }

  Characteristic _require(
    Service service,
    String uuid, {
    bool readable = false,
    bool notifiable = false,
    bool writableWithResponse = false,
  }) {
    final expected = Uuid.parse(uuid);
    for (final characteristic in service.characteristics) {
      if (characteristic.id != expected) {
        continue;
      }
      if (readable && !characteristic.isReadable) {
        throw StateError('Characteristic $uuid is not readable.');
      }
      if (notifiable && !characteristic.isNotifiable) {
        throw StateError('Characteristic $uuid is not notifiable.');
      }
      if (writableWithResponse && !characteristic.isWritableWithResponse) {
        throw StateError('Characteristic $uuid is not writable-with-response.');
      }
      return characteristic;
    }
    throw StateError('Required characteristic $uuid is missing.');
  }

  QualifiedCharacteristic _qualified(String deviceId, String uuid) {
    return QualifiedCharacteristic(
      deviceId: deviceId,
      serviceId: Uuid.parse(BleUuids.service),
      characteristicId: Uuid.parse(uuid),
    );
  }

  void _onRadar(int generation, List<int> bytes) {
    _acceptRadar(generation, bytes, fromSnapshot: false);
  }

  void _onVital(int generation, List<int> bytes) {
    _acceptVital(generation, bytes);
  }

  void _onStatus(int generation, List<int> bytes) {
    final parsed = _acceptStatus(generation, bytes);
    if (parsed.identityMismatch) {
      unawaited(_fail(generation, 'DEVICE_STATUS boot identity mismatch.'));
    }
  }

  void _acceptRadar(
    int generation,
    List<int> bytes, {
    required bool fromSnapshot,
  }) {
    if (generation != _generation || _disposed) {
      return;
    }
    final result = decoder.decodeRadar(bytes);
    if (result is PacketDecodeSuccess<RadarPacket>) {
      final packet = result.value;
      if (!shouldAcceptSequence(packet.header.sequenceNumber, _radarSeq)) {
        return;
      }
      _radarSeq = packet.header.sequenceNumber;
      _emit(
        BleLinkUpdate(
          generation: generation,
          phase: _phase,
          radar: packet,
          fromSnapshot: fromSnapshot,
        ),
      );
      return;
    }
    _emit(
      BleLinkUpdate(
        generation: generation,
        phase: _phase,
        decodeRejected: true,
      ),
    );
  }

  void _acceptVital(int generation, List<int> bytes) {
    if (generation != _generation || _disposed) {
      return;
    }
    final result = decoder.decodeVital(bytes);
    if (result is PacketDecodeSuccess<VitalPacket>) {
      final packet = result.value;
      if (!shouldAcceptSequence(packet.header.sequenceNumber, _vitalSeq)) {
        return;
      }
      _vitalSeq = packet.header.sequenceNumber;
      _emit(
        BleLinkUpdate(generation: generation, phase: _phase, vitals: packet),
      );
      return;
    }
    _emit(
      BleLinkUpdate(
        generation: generation,
        phase: _phase,
        decodeRejected: true,
      ),
    );
  }

  ({DeviceStatusPacket? packet, bool identityMismatch}) _acceptStatus(
    int generation,
    List<int> bytes,
  ) {
    if (generation != _generation || _disposed) {
      return (packet: null, identityMismatch: false);
    }
    final result = decoder.decodeDeviceStatus(bytes);
    if (result is! PacketDecodeSuccess<DeviceStatusPacket>) {
      _emit(
        BleLinkUpdate(
          generation: generation,
          phase: _phase,
          decodeRejected: true,
        ),
      );
      return (packet: null, identityMismatch: false);
    }
    final packet = result.value;
    final info = _deviceInfo;
    if (info != null && packet.bootIdentifier != info.bootIdentifier) {
      return (packet: null, identityMismatch: true);
    }
    if (!shouldAcceptSequence(packet.header.sequenceNumber, _statusSeq)) {
      return (packet: packet, identityMismatch: false);
    }
    _statusSeq = packet.header.sequenceNumber;
    _emit(
      BleLinkUpdate(
        generation: generation,
        phase: _phase,
        deviceStatus: packet,
      ),
    );
    return (packet: packet, identityMismatch: false);
  }

  BleLinkPhase get _phase {
    if (_ready) {
      return BleLinkPhase.ready;
    }
    return BleLinkPhase.initializingTelemetry;
  }

  Future<void> _fail(int generation, String message) async {
    if (generation != _generation || _disposed) {
      return;
    }
    await _tearDown(error: message);
  }

  Future<void> _tearDown({bool disconnecting = false, String? error}) async {
    final generation = _generation;
    _generation++;
    _ready = false;
    if (disconnecting) {
      _emit(
        BleLinkUpdate(
          generation: generation,
          phase: BleLinkPhase.disconnecting,
        ),
      );
    }
    await _cancelSubscriptions();
    await _connectionSub?.cancel();
    _connectionSub = null;
    _deviceId = null;
    _deviceInfo = null;
    _radarSeq = null;
    _vitalSeq = null;
    _statusSeq = null;
    _emit(
      BleLinkUpdate(
        generation: _generation,
        phase: error == null ? BleLinkPhase.disconnected : BleLinkPhase.error,
        errorMessage: error,
      ),
    );
  }

  Future<void> _cancelSubscriptions() async {
    await _radarSub?.cancel();
    _radarSub = null;
    await _vitalSub?.cancel();
    _vitalSub = null;
    await _statusSub?.cancel();
    _statusSub = null;
  }

  Future<void> _exclusive(Future<void> Function() action) {
    final previous = _tail;
    final gate = Completer<void>();
    _tail = gate.future;
    return previous.then((_) => action()).whenComplete(gate.complete);
  }

  void _emit(BleLinkUpdate update) {
    if (_disposed || _updates.isClosed) {
      return;
    }
    _updates.add(update);
  }

  String _bleError(BleStatus status) {
    switch (status) {
      case BleStatus.poweredOff:
        return 'Bluetooth is turned off.';
      case BleStatus.unauthorized:
        return 'Bluetooth use is unauthorized.';
      case BleStatus.unsupported:
        return 'Bluetooth Low Energy is unsupported.';
      case BleStatus.locationServicesDisabled:
        return 'Location services are disabled.';
      case BleStatus.unknown:
      case BleStatus.ready:
        return 'Bluetooth is not ready.';
    }
  }
}
