# Contribution ledger

Append-only chronological checkpoint entries. Do not rewrite history.
Do not invent verification.

Statuses: PENDING, IN PROGRESS, VERIFIED COMPLETE, PARTIAL, BLOCKED.

Physical verification is tracked independently. VERIFIED COMPLETE means
the authorized implementation and relevant automated checks passed. It
does not imply real hardware validation.

## CP-00 — 2026-11-28

- **Checkpoint identifier:** CP-00
- **Date:** 2026-11-28
- **Requested implementation:** Greenfield project intelligence, canonical BLE protocol, Flutter Android foundation, immutable packet models, strict binary decoder, deterministic decoder tests. No live BLE.
- **Actual implementation:** Empty workspace initialized as Android-only Flutter package `resqsense`. Added AGENTS.md, checkpoint skill, canonical docs, protocol specification, shared test vectors, protocol constants, packet models, PacketDecoder, and targeted tests that consume `protocol/test_vectors.json`.
- **Exact files created or modified:**
  - Created by `flutter create --platforms=android --project-name resqsense --no-pub .` (35 scaffold files, including `pubspec.yaml`, `lib/main.dart`, `android/`, `test/widget_test.dart`).
  - `AGENTS.md`, `README.md`, `contribution-ledger.md`
  - `.cursor/skills/resqsense-checkpoint/SKILL.md`
  - `docs/PROJECT_SPECIFICATION.md`, `docs/ARCHITECTURE.md`, `docs/IMPLEMENTATION_PLAN.md`, `docs/FRONTEND_CONTRACT.md`, `docs/VALIDATION_PLAN.md`
  - `protocol/specification.md`, `protocol/test_vectors.json`
  - `lib/core/protocol/ble_uuids.dart`, `lib/core/protocol/protocol_constants.dart`, `lib/core/protocol/packet_decoder.dart`
  - `lib/data/models/sensor_packets.dart`
  - `test/protocol/packet_decoder_test.dart`
  - Modified `pubspec.yaml` description only.
- **Existing systems reused:** Newly generated Flutter Android scaffold (package name `resqsense`, default `lib/main.dart`, `material_ui` / `cupertino_icons` / `flutter_lints`). No prior ResQsense application code existed.
- **Dependency changes:** `flutter pub get` after `--no-pub` create. No new direct dependencies. Transitive/SDK packages resolved as created by Flutter 3.50.1. Planned BLE/Riverpod/audio/sqlite packages were not installed.
- **Verification commands:**
  - `C:\flutter\flutter\bin\flutter.bat --version`
  - `C:\flutter\flutter\bin\flutter.bat create --platforms=android --project-name resqsense --no-pub .`
  - `C:\flutter\flutter\bin\flutter.bat pub get`
  - `C:\flutter\flutter\bin\dart.bat format lib/core/protocol lib/data/models test/protocol`
  - `C:\flutter\flutter\bin\flutter.bat analyze lib/core/protocol lib/data/models test/protocol` (rerun after removing an unnecessary import)
  - `C:\flutter\flutter\bin\flutter.bat test test/protocol/packet_decoder_test.dart`
  - Required-path existence check
- **Actual verification outcomes:** Flutter 3.50.1 / Dart 3.14.0. Analyze: no issues. Tests: **23 passed, 0 failed**. All listed documentation and source paths exist. Skill frontmatter `name: resqsense-checkpoint` present.
- **Physical verification status:** PENDING
- **Known limitations:** Decoder unit tests only. No live BLE, alarms, persistence, or frontend API. Test vectors are not hardware recordings. `flutter` is not on PATH; SDK used via `C:\flutter\flutter\bin\flutter.bat`.
- **Blockers:** None for CP-00 automated acceptance.
- **Deferred work:** CP-01 through CP-08 (permissions, discovery, GATT, alarms, assessment, reliability, SQLite, frontend, physical validation).
- **Final checkpoint status:** VERIFIED COMPLETE (implementation + automated). PHYSICAL VERIFICATION PENDING.

## CP-01 — 2026-11-28

- **Checkpoint identifier:** CP-01
- **Date:** 2026-11-28
- **Requested implementation:** context.md continuity, AGENTS/SKILL Git+handoff policy, Android BLE permissions, real discovery lifecycle, diagnostic entry, targeted verification, commit/push.
- **Actual implementation:** Permission and discovery services, RescueDevice, advertisement matching, standalone diagnostic, AndroidManifest BLE permissions, authorized packages. No GATT/connect. Debug APK build was started then stopped at human request.
- **Exact files created or modified:**
  - `context.md`, `AGENTS.md`, `.cursor/skills/resqsense-checkpoint/SKILL.md`
  - `pubspec.yaml`, `pubspec.lock`
  - `android/app/src/main/AndroidManifest.xml`
  - `lib/data/models/rescue_device.dart`
  - `lib/services/permission_service.dart`, `ble_discovery_matching.dart`, `ble_discovery_service.dart`
  - `lib/main_ble_diagnostic.dart`
  - `test/services/ble_discovery_matching_test.dart`
  - `README.md`, `docs/ARCHITECTURE.md`, `docs/IMPLEMENTATION_PLAN.md`, `docs/VALIDATION_PLAN.md`, `docs/FRONTEND_CONTRACT.md`, `contribution-ledger.md`
- **Existing systems reused:** `BleUuids`, Flutter Android scaffold, `lib/main.dart` production entry (unchanged), decoder/protocol (unchanged).
- **Dependency changes:** `flutter_reactive_ble` 5.6.0, `permission_handler` 12.0.3, `device_info_plus` 12.4.0 (plus transitives). No Riverpod/audio/sqlite.
- **Verification commands:**
  - `flutter pub get`
  - `dart format lib/data/models/rescue_device.dart lib/services lib/main_ble_diagnostic.dart test/services`
  - `flutter analyze lib/data/models/rescue_device.dart lib/services lib/main_ble_diagnostic.dart test/services` (no issues after import/`String?` fixes)
  - `flutter test test/services/ble_discovery_matching_test.dart` (4 passed)
  - `flutter build apk --debug -t lib/main_ble_diagnostic.dart` started, then stopped by human during `assembleDebug`
- **Actual verification outcomes:** Analyze clean. Matching tests 4/4. Debug APK not completed. Decoder tests not rerun (decoder unchanged).
- **Physical verification status:** PENDING
- **Known limitations:** Name-only match is not GATT proof. No connect. RSSI is not distance or confidence. `flutter` via `C:\flutter\flutter\bin\flutter.bat`.
- **Blockers:** None for software implementation. Automated APK check deferred to human.
- **Deferred work:** Human debug run and ESP32 scan (V02/V03). CP-02 GATT.
- **Final checkpoint status:** PARTIAL (implementation complete; automated PARTIAL; physical PENDING).
