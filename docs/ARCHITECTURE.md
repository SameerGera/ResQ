# ResQsense architecture

This document describes the **selected** architecture. CP-00 implements
only the Flutter project foundation, protocol constants, immutable
packet models, and a pure-Dart decoder. Later boxes are planned.

## Data pipeline

```text
Physical sensors
  -> ESP32 acquisition and aggregation
  -> SoftAP HTTP JSON /telemetry          [CP-03M active; provisional]
  -> JSON telemetry decoder              [implemented CP-03M]
  -> Sensor repository                   [CP-03 detection state; Wi-Fi transport]
  -> Detection engine                    [implemented CP-03]
  -> Alarm and foreground wake lock      [implemented CP-03]
  -> Assessment engine                   [implemented CP-04]
  -> Persistence                         [implemented CP-06]
  -> Riverpod reactive state             [planned]
  -> Frontend (separate codebase)
```

Active contract: `protocol/wifi_json_specification.md` (provisional).
Historical BLE: `protocol/specification.md` (superseded).

## Firmware responsibilities (firmware team)

- Radar UART acquisition (HLK-LD2410D).
- MAX30100 I2C acquisition.
- Optical contact detection.
- Measurement validity and sensor health.
- Radar and contact episode counters.
- Explicit JSON telemetry document (provisional; hardware-owned).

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
- Must consume backend state; must not own HTTP polling or decode logic.

## Planned dependencies (do not install until the requiring checkpoint)

- `flutter_reactive_ble` (removed CP-03M; historical)
- `permission_handler` (removed CP-03M)
- `device_info_plus` (removed CP-03M)
- `flutter_riverpod` (later)
- `audioplayers` (installed CP-03)
- `vibration` (installed CP-03)
- `wakelock_plus` (installed CP-03)
- `sqflite` (installed CP-06)
- `path` (installed CP-06)

CP-00 used the Flutter SDK, `flutter_test`, and packages created by
`flutter create`. CP-01 added BLE packages; CP-03M removed them from the
active application.

## Invariants

- One application-level Wi-Fi telemetry owner.
- No HTTP polling inside widgets.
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
| Android BLE permissions and discovery | Historical CP-01; superseded by SoftAP join |
| Live BLE GATT connection and telemetry | Historical CP-02; superseded CP-03M |
| Radar detection, alarm, vibration, wake lock | Implemented (CP-03); reused by CP-03M |
| SoftAP HTTP JSON telemetry | Implemented (CP-03M); provisional firmware contract; PENDING verify |
| Automatic optical assessment | Implemented (CP-04); human verify PENDING |
| Network recovery and session ordering | Implemented (CP-05); human verify PENDING |
| SQLite persistence | Implemented (CP-06); human verify PENDING |
| Frontend integration | Planned (CP-07) |
| Physical validation | Planned (CP-08) |
