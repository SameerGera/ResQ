# ResQsense

Experimental low-cost search-and-rescue sensing probe. An ESP32-C6
handheld stick publishes 24 GHz presence radar and optical pulse
oximeter measurements to a Flutter Android app over Wi-Fi SoftAP JSON.

This is a prototype, not a clinically or operationally validated
rescue instrument.

## Hardware

- SmartElex ESP32-C6 Pico (SoftAP JSON telemetry; BLE GATT historical)
- Hi-Link HLK-LD2410D 24 GHz presence radar
- MAX30100 optical pulse oximeter
- Physical test phone: OnePlus 13R (when hardware work is authorized)

Radar and optical sensors sit on opposite ends of the stick. Firmware
is owned by the hardware team (PlatformIO / Arduino) and is not in
this repository.

## Architecture (planned vs implemented)

Active pipeline: sensors → ESP32 aggregation → SoftAP HTTP JSON →
JSON decoder → repository / detection / alarm. BLE GATT is historical.

**Implemented:** CP-00 historical BLE decoder. CP-03 detection/alarm.
CP-03M SoftAP JSON transport, CP-04 optical assessment, CP-05 network
recovery, and CP-06 local SQLite history. Firmware agreement and human
analysis, tests, APK build, and ESP32 verification are pending.

Production frontend integration is deferred.

Details: `docs/ARCHITECTURE.md`, `protocol/wifi_json_specification.md`,
`docs/SECURITY.md`.

## Prerequisites

- Flutter SDK (development used 3.50.1 / Dart 3.14.0)
- Android toolchain for later device checkpoints
- Physical ESP32 hardware is required for SoftAP and sensor acceptance

## Commands (implemented functionality)

```text
flutter pub get
flutter test test/protocol/json_telemetry_decoder_test.dart
flutter test test/domain/detection_engine_test.dart
flutter build apk --debug -t lib/main_wifi_diagnostic.dart
flutter run -t lib/main_wifi_diagnostic.dart
```

Historical BLE decoder tests remain
`flutter test test/protocol/packet_decoder_test.dart`.
Those bytes are not live sensor readings.

Diagnostic: `flutter run -t lib/main_wifi_diagnostic.dart`

Join SSID `ResQsense-01` in Android Wi-Fi settings, Connect, observe
decoded radar/vitals. Disconnect must drop live readings. Physical
verification is human-owned. JSON contract is provisional.

## Canonical documentation

- `AGENTS.md` — executor rules
- `docs/PROJECT_SPECIFICATION.md` — product requirements
- `docs/ARCHITECTURE.md` — planned data pipeline
- `docs/IMPLEMENTATION_PLAN.md` — gated checkpoints
- `docs/FRONTEND_CONTRACT.md` — planned frontend API
- `docs/VALIDATION_PLAN.md` — acceptance matrix
- `protocol/wifi_json_specification.md` — provisional SoftAP JSON contract
- `protocol/specification.md` — historical BLE wire contract (superseded)
- `contribution-ledger.md` — chronological implementation evidence

## Limitations

Radar reports possible presence, not identity or confirmed occupancy.
Advertised radar range is not rubble penetration depth. No detection
does not prove absence of humans. Failed pulse acquisition does not
establish death. Automatic radar-to-vital association is unconfirmed.
See `docs/PROJECT_SPECIFICATION.md`.
