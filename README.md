# ResQsense

Experimental low-cost search-and-rescue sensing probe. An ESP32-C6
handheld stick publishes 24 GHz presence radar and optical pulse
oximeter measurements to a Flutter Android app over BLE GATT.

This is a prototype, not a clinically or operationally validated
rescue instrument.

## Hardware

- SmartElex ESP32-C6 Pico (BLE peripheral / GATT server)
- Hi-Link HLK-LD2410D 24 GHz presence radar
- MAX30100 optical pulse oximeter
- Physical test phone: OnePlus 13R (when hardware work is authorized)

Radar and optical sensors sit on opposite ends of the stick. Firmware
is owned by the hardware team (PlatformIO / Arduino) and is not in
this repository.

## Architecture (planned vs implemented)

Planned pipeline: sensors → ESP32 → BLE packets → Flutter connection
service → binary decoder → repositories and engines → Riverpod →
separately developed frontend.

**Implemented:** CP-00 decoder. CP-01 discovery. CP-02 GATT connection
and live telemetry. CP-03 radar detection engine, finite audible
alarm, vibration, acknowledgement, and foreground wake lock. Human
analyze/test/build and physical ESP32 verification are pending.

**Not implemented:** assessment lifecycle, SQLite, Riverpod production
frontend integration, and firmware.

Details: `docs/ARCHITECTURE.md`, `protocol/specification.md`.

## Prerequisites

- Flutter SDK (development used 3.50.1 / Dart 3.14.0)
- Android toolchain for later device checkpoints
- Physical ESP32 hardware is required for BLE and sensor acceptance

## Commands (implemented functionality)

```text
flutter pub get
flutter test test/services/ble_discovery_matching_test.dart
flutter run -t lib/main_ble_diagnostic.dart
```

Decoder tests remain `flutter test test/protocol/packet_decoder_test.dart`.
Those bytes are deterministic unit-test inputs, not live sensor readings.

Diagnostic: `flutter run -t lib/main_ble_diagnostic.dart`

Scan, select a candidate, Connect, observe decoded radar/vitals/status.
Disconnect must drop live readings. Physical verification is human-owned.

## Canonical documentation

- `AGENTS.md` — executor rules
- `docs/PROJECT_SPECIFICATION.md` — product requirements
- `docs/ARCHITECTURE.md` — planned data pipeline
- `docs/IMPLEMENTATION_PLAN.md` — gated checkpoints
- `docs/FRONTEND_CONTRACT.md` — planned frontend API
- `docs/VALIDATION_PLAN.md` — acceptance matrix
- `protocol/specification.md` — BLE wire contract
- `contribution-ledger.md` — chronological implementation evidence

## Limitations

Radar reports possible presence, not identity or confirmed occupancy.
Advertised radar range is not rubble penetration depth. No detection
does not prove absence of humans. Failed pulse acquisition does not
establish death. Automatic radar-to-vital association is unconfirmed.
See `docs/PROJECT_SPECIFICATION.md`.
