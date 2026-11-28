# ResQsense architecture

This document describes the **selected** architecture. CP-00 implements
only the Flutter project foundation, protocol constants, immutable
packet models, and a pure-Dart decoder. Later boxes are planned.

## Data pipeline

```text
Physical sensors
  -> ESP32 acquisition and validation
  -> BLE packet encoder
  -> Flutter BLE discovery               [implemented CP-01]
  -> Flutter BLE connection service      [implemented CP-02]
  -> Binary decoder                      [implemented CP-00]
  -> Sensor repository                   [implemented CP-02 telemetry; CP-03 detection state]
  -> Detection engine                    [implemented CP-03]
  -> Alarm and foreground wake lock      [implemented CP-03]
  -> Assessment engine                   [planned]
  -> Persistence                         [planned]
  -> Riverpod reactive state             [planned]
  -> Frontend (separate codebase)
```

Binary layouts: `protocol/specification.md`.

## Firmware responsibilities (firmware team)

- Radar UART acquisition (HLK-LD2410D).
- MAX30100 I2C acquisition.
- Optical contact detection.
- Measurement validity and sensor health.
- Radar and contact episode counters.
- Explicit BLE serialization (not native C++ struct dumps).

## Mobile responsibilities (this repository, later checkpoints)

- Discovery and connection lifecycle.
- Packet validation and decoding (decoder: CP-00).
- Stream freshness.
- Detection episode management and audible alerts.
- Automatic assessment lifecycle.
- Reconnection.
- Local history.
- Reactive frontend state.

## Frontend responsibilities (separate)

- Rendering, device selection, monitoring controls.
- Live sensor visualization and historical event presentation.
- Must consume backend state; must not own Bluetooth or decode logic.

## Planned dependencies (do not install until the requiring checkpoint)

- `flutter_reactive_ble` (installed CP-01)
- `permission_handler` (installed CP-01)
- `device_info_plus` (installed CP-01; runtime Android SDK)
- `flutter_riverpod` (later)
- `audioplayers` (installed CP-03)
- `vibration` (installed CP-03)
- `wakelock_plus` (installed CP-03)
- `sqflite` (later)

CP-00 used the Flutter SDK, `flutter_test`, and packages created by
`flutter create`. CP-01 added the BLE discovery packages above.

## Invariants

- One application-level BLE owner.
- No Bluetooth subscriptions inside widgets.
- Independent sensor streams.
- No runtime simulation or fabricated readings.
- No cloud.
- No native Kotlin backend.
- No AI dependencies.
- No manual assessment switching.
- Missing readings are null, not fabricated zero values.

## Implemented vs planned

| Area | Status |
| --- | --- |
| Flutter Android project | Implemented (CP-00) |
| Protocol spec and test vectors | Implemented (CP-00) |
| Packet models and decoder | Implemented (CP-00) |
| Android BLE permissions and discovery | Implemented (CP-01); physical discovery PENDING |
| Live BLE GATT connection and telemetry | Implemented (CP-02); human compile/physical PENDING |
| Radar detection, alarm, vibration, wake lock | Implemented (CP-03); human analyze/test/build/physical PENDING |
| Assessment, reliability | Planned (CP-04–CP-05) |
| SQLite persistence | Planned (CP-06) |
| Frontend integration | Planned (CP-07) |
| Physical validation | Planned (CP-08) |
