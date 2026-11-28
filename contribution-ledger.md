# Contribution ledger

Public product narrative: `README.md`. This ledger stays chronological
implementation and verification evidence. Do not treat README as a defect log.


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

## CP-02 — 2026-11-28

- **Checkpoint identifier:** CP-02
- **Date:** 2026-11-28
- **Requested implementation:** Shared BLE owner, explicit connection/disconnect, GATT validation, DEVICE_INFO decode, boot-id compatibility, independent radar/vital/status subscriptions, typed RescueState repository, diagnostic telemetry display, human-owned verification policy. No builds/tests by agent. No verified commit until human evidence.
- **Actual implementation:** RescueRepository owns one FlutterReactiveBle, BleDiscoveryService, and BleConnectionService. Connect stops scan, 10s connection timeout, GATT characteristic property checks, CP-00 decoder on DEVICE_INFO and notifies, wraparound sequence gating, freshness 2s/3s/3s, session generation invalidation. Diagnostic: select, connect, cancel, disconnect, decoded fields. CONTROL not written. No alarms.
- **Exact files created or modified:**
  - `AGENTS.md`, `.cursor/skills/resqsense-checkpoint/SKILL.md`, `context.md`
  - `lib/core/protocol/sequence.dart`
  - `lib/data/models/rescue_state.dart`
  - `lib/data/repositories/rescue_repository.dart`
  - `lib/services/ble_connection_service.dart`
  - `lib/main_ble_diagnostic.dart`
  - `test/core/sequence_test.dart` (not executed)
  - `README.md`, `docs/ARCHITECTURE.md`, `docs/IMPLEMENTATION_PLAN.md`, `docs/FRONTEND_CONTRACT.md`, `docs/VALIDATION_PLAN.md`, `contribution-ledger.md`
- **Existing systems reused:** flutter_reactive_ble, PermissionService, BleDiscoveryService plugin instance, RescueDevice, BleUuids, PacketDecoder, packet models.
- **Dependency changes:** none
- **Verification commands:** none executed by agent (human-owned policy).
- **Actual verification outcomes:** Not run. PENDING.
- **Physical verification status:** PENDING. CP-01 physical discovery also still PENDING.
- **Known limitations:** Firmware may be absent. Name match is not authentication. Freshness defaults are provisional. No automatic reconnection (CP-05).
- **Blockers:** None for software implementation. Git Phase 2 (commit/push) waits for human verification evidence.
- **Deferred work:** Human analyze/test/run and ESP32 connect. CP-03 alarms.
- **Final checkpoint status:** PARTIAL (IMPLEMENTED; automated PENDING; physical PENDING).

## CP-02 human analysis — 2026-11-28 (evidence appended during CP-03)

- **Checkpoint identifier:** CP-02 (human-owned verification; not converted to VERIFIED COMPLETE)
- **Date:** 2026-11-28
- **Requested implementation:** Human `flutter analyze` and debug APK (not agent-executed).
- **Actual implementation:** None. Evidence only.
- **Exact files created or modified:** none in this evidence entry.
- **Existing systems reused:** n/a
- **Dependency changes:** none
- **Verification commands:** Human: `flutter analyze`. Human: `flutter build apk --debug -t lib/main_ble_diagnostic.dart`.
- **Actual verification outcomes:** Analyze: 0 errors, 0 warnings, 3 informational `prefer_initializing_formals` at `lib/services/ble_connection_service.dart` constructor fields `_permissions`, `_discovery`, `_decoder` (lines 55–57 as then written). Debug APK: FAILED during Android project configuration; required NDK `28.2.13676358`; SDK manager failed to install NDK. Compilation NOT verified.
- **Physical verification status:** PENDING
- **Known limitations:** NDK environment blocker. Do not change Gradle/Flutter SDK/Android SDK/NDK.
- **Blockers:** NDK install failure.
- **Deferred work:** Combined CP-02/CP-03 verification after CP-03. Human authorized CP-03 before CP-02 verification completed.
- **Final checkpoint status:** CP-02 remains PARTIAL.

## CP-02 follow-up (lint formals) — 2026-11-28 (performed during CP-03)

- **Checkpoint identifier:** CP-02 follow-up
- **Date:** 2026-11-28
- **Requested implementation:** Correct three `prefer_initializing_formals` findings without changing constructor contract.
- **Actual implementation:** Named parameters remain `permissions`, `discovery`, `decoder`. Fields are now initializing formals of the same public names (not `this._x`). Call sites unchanged. Snapshot vs notify flag `fromSnapshot` added on `BleLinkUpdate` for CP-03 live-vs-cache distinction.
- **Exact files created or modified:** `lib/services/ble_connection_service.dart` (overlap with CP-03 snapshot flag).
- **Existing systems reused:** BleConnectionService constructor API.
- **Dependency changes:** none
- **Verification commands:** none executed by agent.
- **Actual verification outcomes:** Not run. PENDING.
- **Physical verification status:** PENDING
- **Known limitations:** Analyze not re-run.
- **Blockers:** none for this lint change.
- **Deferred work:** Human `flutter analyze`.
- **Final checkpoint status:** Implementation of the three formals: done; verification PENDING.

## CP-03 — 2026-11-28

- **Checkpoint identifier:** CP-03
- **Date:** 2026-11-28
- **Requested implementation:** Detection engine, finite audible alarm, vibration, acknowledgement, foreground wake lock, diagnostic, deterministic tests, original WAV, authorized deps. No analyze/test/build/commit/push. No CP-04.
- **Actual implementation:** DetectionEngine keys episodes as deviceId|bootId|episode; live notify only; 100-event bound; AlarmService single AudioPlayer + independent vibration; MonitoringService wakelock_plus with generation cancel; RescueRepository/RescueState extended; diagnostic alert panel; tests written not executed.
- **Exact files created or modified:**
  - Created: `lib/data/models/detection_event.dart`, `lib/domain/detection_engine.dart`, `lib/services/alarm_service.dart`, `lib/services/monitoring_service.dart`, `assets/audio/detection_alarm.wav`, `test/domain/detection_engine_test.dart`
  - Modified: `lib/data/models/rescue_state.dart`, `lib/data/repositories/rescue_repository.dart`, `lib/main_ble_diagnostic.dart`, `lib/services/ble_connection_service.dart` (formals + fromSnapshot), `pubspec.yaml`, `pubspec.lock`, `android/app/src/main/AndroidManifest.xml` (VIBRATE), `context.md`, `contribution-ledger.md`, `docs/ARCHITECTURE.md`, `docs/IMPLEMENTATION_PLAN.md`, `docs/FRONTEND_CONTRACT.md`, `docs/VALIDATION_PLAN.md`, `README.md`
- **Existing systems reused:** FlutterReactiveBle owner, BleConnectionService, PermissionService, PacketDecoder, sequence utils, RadarPacket, RescueRepository, RescueState, diagnostic, CP-02 freshness.
- **Dependency changes:** Direct: `audioplayers` 6.8.1, `vibration` 3.2.1, `wakelock_plus` 1.5.2. Transitives via `flutter pub add` only. No `flutter pub upgrade`.
- **Verification commands:** Agent: `flutter pub add audioplayers vibration wakelock_plus`; Python stdlib WAV generation; `dart format` on changed Dart files; read-only git. Did not run analyze/test/build.
- **Actual verification outcomes:** Not run. PENDING. No application builds, tests, static analysis, emulator launches, or physical execution performed.
- **Physical verification status:** PENDING
- **Known limitations:** NDK blocker still prevents APK. Cached GATT radar snapshot cannot alarm. Wake lock is foreground READY only. No SQLite. No assessment.
- **Blockers:** Prior NDK environment blocker (unchanged). Git commit/push not authorized.
- **Deferred work:** Human analyze, `flutter test test/core/sequence_test.dart`, `flutter test test/domain/detection_engine_test.dart`, debug APK after NDK, OnePlus 13R physical steps. Commit after human verification if separately authorized. CP-04 not started.
- **Final checkpoint status:** PARTIAL (IMPLEMENTED; automated PENDING; physical PENDING).

## CP-03A — 2026-11-28

- **Checkpoint identifier:** CP-03A
- **Date:** 2026-11-28
- **Requested implementation:** Correct human debug-APK blockers: unresolved audio/vibration/wakelock packages, two invalid BLE imports, compileSdk 36 vs reactive_ble_mobile 37. Defer device_info_plus Kotlin warning. Persist communication policy. No analyze/test/build, no Git write, no CP-04.
- **Actual implementation:** Dependencies already declared (`audioplayers` ^6.8.1, `vibration` ^3.2.1, `wakelock_plus` ^1.5.2) and locked. Ran `flutter pub get` (Got dependencies). On-disk imports already `packet_decoder.dart` and `ble_discovery_service.dart`; matching filenames exist; no rename. AGP `com.android.application` 9.3.1; set `compileSdk = 37` only. Alarm/vibration/wake-lock call sites match resolved APIs; no API edits. Asset `assets/audio/detection_alarm.wav` present and declared. COMMUNICATION HARD added to AGENTS.md and SKILL.md.
- **Exact files created or modified:** `android/app/build.gradle.kts`, `AGENTS.md`, `.cursor/skills/resqsense-checkpoint/SKILL.md`, `context.md`, `contribution-ledger.md`
- **Existing systems reused:** CP-03 packages, BleConnectionService, AlarmService, MonitoringService.
- **Dependency changes:** none added. Resolved after `flutter pub get`: audioplayers 6.8.1, vibration 3.2.1, wakelock_plus 1.5.2.
- **Verification commands:** Agent: `flutter pub get`. Agent did not run analyze/test/build.
- **Actual verification outcomes:** Not run. PENDING. Human prior APK: FAILED 9m 1s. NDK no longer the observed blocker.
- **Physical verification status:** PENDING
- **Known limitations:** device_info_plus Kotlin Gradle Plugin future-compatibility warning deferred. Compilation unverified after this correction.
- **Blockers:** None remaining in authorized source correction. Human rebuild required.
- **Deferred work:** Human analyze, tests, debug APK. Git commit/push not authorized. CP-04 not started.
- **Final checkpoint status:** PARTIAL (corrective implementation done; automated PENDING; physical PENDING).

## CP-03M — 2026-11-28

- **Checkpoint identifier:** CP-03M
- **Date:** 2026-11-28
- **Requested implementation:** Supersede BLE GATT with ESP32 SoftAP HTTP JSON telemetry; reuse detection/alarm/monitoring; retire unused BLE dependencies; provisional firmware contract; no analyze/test/build; no Git write; no CP-04.
- **Actual implementation:** dart:io 1 Hz GET poller with one in-flight request, timeouts, 16 KiB cap, session generation; strict JSON decoder mapping to existing packet models; RescueRepository consumes validated documents; duplicate sequence does not refresh observations or re-arm alarms; BLE plugin sources and diagnostic removed from the active tree (history retained in Git); compileSdk restored to `flutter.compileSdkVersion`; INTERNET + domain-scoped cleartext for 192.168.4.1; diagnostic `lib/main_wifi_diagnostic.dart`.
- **Exact files created:** `lib/core/protocol/wifi_transport.dart`, `lib/core/protocol/json_telemetry_decoder.dart`, `lib/services/wifi_telemetry_service.dart`, `lib/main_wifi_diagnostic.dart`, `protocol/wifi_json_specification.md`, `protocol/wifi_test_vectors.json`, `test/protocol/json_telemetry_decoder_test.dart`, `android/app/src/main/res/xml/network_security_config.xml`
- **Exact files removed (active tree):** `lib/main_ble_diagnostic.dart`, `lib/services/ble_connection_service.dart`, `lib/services/ble_discovery_service.dart`, `lib/services/ble_discovery_matching.dart`, `lib/services/permission_service.dart`, `test/services/ble_discovery_matching_test.dart`
- **Exact files modified:** `lib/data/repositories/rescue_repository.dart`, `lib/data/models/rescue_state.dart`, `lib/data/models/sensor_packets.dart` (nullable firmware ints), `pubspec.yaml`, `android/app/src/main/AndroidManifest.xml`, `android/app/build.gradle.kts`, `protocol/specification.md` (superseded banner), `AGENTS.md`, docs, README, `context.md`, `contribution-ledger.md`
- **Existing systems reused:** DetectionEngine, AlarmService, MonitoringService, RadarPacket/VitalPacket/Device* models, freshness windows (2s/3s/3s vs 1 Hz), alarm WAV, audioplayers/vibration/wakelock_plus.
- **Dependency changes:** Removed `flutter_reactive_ble`, `permission_handler`, `device_info_plus`. Kept audioplayers 6.8.1, vibration 3.2.1, wakelock_plus 1.5.2. No new networking package.
- **Verification commands:** Agent: `flutter pub get`; `dart format` on changed Dart. Did not run analyze/test/build.
- **Actual verification outcomes:** Not run. PENDING. Historical BLE APK/analyze evidence preserved; not converted to verified Wi-Fi interoperability.
- **Physical verification status:** PENDING
- **Known limitations:** JSON SSID/IP/path/fields provisional. Cleartext allowed only for 192.168.4.1. Alternate diagnostic endpoints may be blocked by Android cleartext policy. Historical BLE decoder files remain unused by the active app.
- **Blockers:** Firmware contract unconfirmed. Compilation unverified.
- **Deferred work:** Human pub get/analyze/tests/debug APK; hardware-team JSON agreement; CP-04 not started. Git commit/push not authorized this checkpoint.
- **Final checkpoint status:** PARTIAL (IMPLEMENTED; automated PENDING; physical PENDING).

## CP-04 — 2026-11-28

- **Checkpoint identifier:** CP-04
- **Date:** 2026-11-28
- **Requested implementation:** Automatic optical assessment from existing JSON vitals; live vs historical measurements; independent radar; diagnostic; tests. No new deps, no analyze/test/build, no Git write, no CP-05.
- **Actual implementation:** AssessmentEngine maps firmware contact/measurement into application phases. Confirmed contact + boot + contactEpisode starts/resumes one in-memory record (cap 100). Live BPM/SpO2 only when confirmed + VALID + firmware validity flags + fresh. Poor signal/stale/contact-end clear live values and keep historical timestamps. Optional unconfirmed detection-event id; no same-person claim. Repository/diagnostic extended. Wi-Fi transport unchanged.
- **Exact files created:** `lib/data/models/assessment_record.dart`, `lib/domain/assessment_engine.dart`, `test/domain/assessment_engine_test.dart`
- **Exact files modified:** `lib/data/models/rescue_state.dart`, `lib/data/repositories/rescue_repository.dart`, `lib/main_wifi_diagnostic.dart`, `docs/ARCHITECTURE.md`, `docs/FRONTEND_CONTRACT.md`, `docs/IMPLEMENTATION_PLAN.md`, `docs/VALIDATION_PLAN.md`, `context.md`, `contribution-ledger.md`
- **Existing systems reused:** RescueRepository, RescueState, VitalPacket, DetectionEngine/alarms/wake-lock, WifiTelemetryService, 3 s vitals freshness, contactEpisode from provisional JSON.
- **Dependency changes:** none
- **Verification commands:** Agent: `dart format` on changed Dart. Did not run analyze/test/build.
- **Actual verification outcomes:** Not run. PENDING. CP-03M compilation/physical remain PENDING.
- **Physical verification status:** PENDING
- **Known limitations:** Firmware JSON still provisional. Assessment identity requires bootId + contactEpisode; optical object omitted cannot start an episode. Radar–optical association is an unconfirmed id only. Missing pulse is not death.
- **Blockers:** Firmware contract unconfirmed. Compilation unverified.
- **Deferred work:** Human analyze/tests/APK/physical. CP-05 not started. Git not authorized.
- **Final checkpoint status:** PARTIAL (IMPLEMENTED; automated PENDING; physical PENDING).

## CP-05 — 2026-11-28

- **Checkpoint identifier:** CP-05
- **Date:** 2026-11-28
- **Requested implementation:** Bounded Wi-Fi recovery, freshness/sequence, boot-id session reset, detection/assessment continuity, diagnostic reliability fields, tests. No new deps, no analyze/test/build, no Git, no CP-06. Human BLE diagnostic path is obsolete; use `lib/main_wifi_diagnostic.dart`.
- **Actual implementation:** RecoveryBackoff 1/2/4/8/10s; one poll loop or one recovery timer; SessionGeneration rejects late work; stop() cancels retries; SessionOrdering uses uint16 wrap helper; duplicate/obsolete do not refresh live; bootId change resets sequence and live packets, keeps history. Diagnostic shows recovering, last success, next retry. Tests in `test/core/reliability_test.dart`.
- **Exact files created:** `lib/core/protocol/recovery_backoff.dart`, `lib/core/protocol/session_ordering.dart`, `test/core/reliability_test.dart`
- **Exact files modified:** `lib/services/wifi_telemetry_service.dart`, `lib/data/models/rescue_state.dart`, `lib/data/repositories/rescue_repository.dart`, `lib/main_wifi_diagnostic.dart`, docs, `context.md`, `contribution-ledger.md`
- **Existing systems reused:** 2s/3s freshness, DetectionEngine keys, AssessmentEngine stale snapshot, session generation pattern, `shouldAcceptSequence`.
- **Dependency changes:** none
- **Verification commands:** Agent: `dart format` on changed Dart. Did not run analyze/test/build.
- **Actual verification outcomes:** Not run. PENDING. Prior BLE-entry APK failure preserved; current entry is `lib/main_wifi_diagnostic.dart`. Compilation not claimed.
- **Physical verification status:** PENDING
- **Known limitations:** Sequence wrap treated as uint16; JSON sequence is provisional. Timeout/sequence reset is not a reboot. Reboot requires `bootId` change. No OS Wi-Fi switching. Background recovery cancelled.
- **Blockers:** Firmware JSON unconfirmed. Compilation unverified.
- **Deferred work:** Human analyze/tests/`flutter build apk --debug -t lib/main_wifi_diagnostic.dart`. CP-06 not started.
- **Final checkpoint status:** PARTIAL (IMPLEMENTED; automated PENDING; physical PENDING).

## CP-06 — 2026-11-28

- **Checkpoint identifier:** CP-06
- **Date:** 2026-11-28
- **Requested implementation:** sqflite persistence of detection/assessment records; event-driven writes; restore without alarms; storage failure must not stop live monitoring; diagnostic; tests. No analyze/test/build, no Git, no CP-07.
- **Actual implementation:** SqliteHistoryStore (schema v1, parameterized inserts, IGNORE detections / REPLACE assessments). HistoryCodec + MemoryHistoryStore for tests. Restore hydrates engines without unacknowledged alarms. Serialized write queue cap 16. Assessment writes coalesced. Diagnostic shows DB ready, counts, storage errors.
- **Exact files created:** `lib/data/history/history_codec.dart`, `history_store.dart`, `memory_history_store.dart`, `sqlite_history_store.dart`, `test/data/history_codec_test.dart`
- **Exact files modified:** RescueRepository, RescueState, DetectionEngine.hydrate, AssessmentEngine.hydrate, `lib/main_wifi_diagnostic.dart`, `pubspec.yaml`/`pubspec.lock`, docs, `context.md`, `contribution-ledger.md`
- **Existing systems reused:** DetectionEvent, AssessmentRecord, in-memory engines, Wi-Fi telemetry, alarms.
- **Dependency changes:** `sqflite` 2.4.6, `path` 1.9.1 (path was transitive, now direct).
- **Verification commands:** Agent: `flutter pub add sqflite path`; `dart format`. Did not run analyze/test/build.
- **Actual verification outcomes:** Not run. PENDING.
- **Physical verification status:** PENDING
- **Known limitations:** Persistence unverified. Restored assessments are historical, not live. Unconfirmed detection association is not identity. Write failures keep in-memory history only.
- **Blockers:** Compilation unverified.
- **Deferred work:** Human tests/APK/restart check. CP-07 not started.
- **Final checkpoint status:** PARTIAL (IMPLEMENTED; automated PENDING; physical PENDING).


## SEC-QA-01 - 2026-11-28

- **Scope:** Reviewed the active diagnostic backend through CP-06, its configuration,
  direct callers, and resolved Android plugins. The CP-03M to CP-06 implementations
  exist in source. The default app target is separate from the Wi-Fi diagnostic.
- **Baseline:** main at `7412805`; cached `origin/main` at the same commit.
  Effective fetch and push URLs matched the authorized remote. No upstream is
  configured. The pre-existing Android Kotlin build cache is now ignored.

| ID | Severity | Location and failure scenario | Correction | Required verification |
| --- | --- | --- | --- | --- |
| SEC-QA-01-01 | Critical | `json_telemetry_decoder.dart`, `rescue_repository.dart` — An unhealthy optical sensor could publish live values and malformed optics could suppress valid radar. Omitted optics left prior values visible. | Gate values on health, contact, status and encoding bounds. Invalidate missing or malformed channels independently and publish combined state atomically. | Decoder regressions and physical missing-section, unhealthy and optical-transition checks. |
| SEC-QA-01-02 | High | `wifi_telemetry_service.dart`, `wifi_transport.dart`, `recovery_backoff.dart` — Slow bodies or drains could stall the poller, old work could survive stop, and an arbitrary endpoint or UI reconnect could bypass expected request boundaries. | Approve one URI, bypass proxies, reject redirects, enforce a total deadline and a streamed size cap, close cancelled sockets, schedule one request and retain bounded 429 cooldowns. | Deterministic service regressions and SoftAP drop/rejoin, background and repeated Connect checks. |
| SEC-QA-01-03 | High | `session_ordering.dart`, `detection_engine.dart` — Reconnect reset sequence state, a previously seen boot could replace the current boot, and the alarm deduplication set grew with every episode. | Retain sequence state across reconnect, reject recently retired boots, and track bounded uint32 episode watermarks. Keep freshness on the monotonic clock. | Wraparound, retired-boot, duplicate and obsolete episode regressions. Confirm real reboot identity. |
| SEC-QA-01-04 | High | `alarm_service.dart`, `monitoring_service.dart`, `rescue_repository.dart` — Late preparation or cancellation could restart an old alert or stop a newer one, and an older wake-lock call could undo the new lifecycle state. | Serialize each native output independently, use generation checks before playback, discard stale diagnostics and order wake-lock changes. | Alarm preparation/cancellation and plugin failure regressions. Check stop, acknowledgement, wake lock and disposal on Android. |
| SEC-QA-01-05 | High | `assessment_engine.dart`, `assessment_record.dart`, `rescue_state.dart` — Cached values could update history or finish an active record after a gap or reboot. A partial sample could inherit the other sensor value and timestamp. | Require fresh packets for changes, interrupt discontinuous episodes, require a matching observed contact end, and keep historical values from one sample. | Assessment gap, completed-episode and partial-sample regressions. Check normal release and interrupted episodes with the probe. |
| SEC-QA-01-06 | High | `rescue_repository.dart`, `history_codec.dart`, `sqlite_history_store.dart` — Startup restored the oldest page and could overwrite live state; teardown could close with writes pending; newer valid values could be skipped. | Restore newest records once within a bounded startup gate. Normalize previously active rows, coalesce pending updates by ID, report storage failures and drain accepted writes before closing. | History and codec regressions. Verify real SQLite persistence after restart, interruption, and re-observation of an existing episode. |
| SEC-QA-01-07 | Medium | Android manifest, network and backup XML, app Gradle, and ignore rules — History was eligible for backup and release used the debug signing key. | Deny general cleartext, exclude databases from backup and transfer, remove debug release signing and ignore local credential files and the Kotlin cache. | Inspect the merged APK manifest and XML; check signing before future release. |
| SEC-QA-01-08 | Medium | README, diagnostic and frontend contract — Backend status and the documented history return type diverged from source. Startup lifecycle and endpoint rejection needed explicit diagnostic behavior. | Correct the API and active Wi-Fi command documentation. Apply foreground policy to the diagnostic and report invalid inputs. | Build the Wi-Fi entry point and confirm the safe endpoint/error states on Android. |

- **Regression files:** `test/core/alarm_service_test.dart`,
  `test/core/wifi_telemetry_service_test.dart`; extended reliability, history,
  assessment, detection and JSON decoder tests.
- **Dependencies:** Unchanged. Resolved Android modules showed no direct
  compileSdk requirement above the installed Flutter app default of 36.
  `device_info_plus` remains transitive. No active BLE package imports.
- **Evidence:** Dart formatting succeeded. Source inspection checked existing
  imports, changed direct callers, package resolution, manifest XML and the
  declared WAV. No app build, static analysis or tests ran. Prior failed
  Android builds, including the obsolete BLE entry-point failure, are preserved.
- **Blocking and deferred:** Firmware JSON and timing provisional. Authenticated
  telemetry and process-restart anti-replay require firmware agreement and
  secure provisioning. Firmware-side rate enforcement and dependency advisories
  remain pending. No frontend integration.
- **Verification and final status:** IMPLEMENTED AT SOURCE / PARTIAL. Use the
  commands in `docs/SECURITY.md`. Analysis, targeted tests, Wi-Fi APK, Android
  configuration, SQLite, and physical probe acceptance remain PENDING.
  No staging, commit, or push.


## SEC-QA-02 - 2026-11-28

- **Human evidence before this patch:** `flutter test` reported 58 passed
  and 8 failures in approximately 35 seconds. SEC-QA-01 remains PARTIAL.
- **Production correction:** `lib/domain/detection_engine.dart` now passes
  nullable identifiers to eligibility checks. The validated boot record
  supplies event identity and deduplication after eligibility succeeds.
- **Test corrections:** `test/domain/detection_engine_test.dart` imports
  the production result model and checks stale-then-fresh alert eligibility.
  `test/core/wifi_telemetry_service_test.dart` dispatches each initial
  zero-duration poll using `pump(Duration.zero)`. The installed Flutter
  binding advances fake timers only when a duration is supplied. All four
  cases had been asserting before the poll ran. Existing assertions,
  positive time advances and production transport are unchanged.
- **Status:** Corrections applied and Dart files formatted. Test rerun
  PENDING. No builds, analyzers, device execution, or Git writes.

```powershell
flutter test test/core/reliability_test.dart test/core/alarm_service_test.dart test/data/history_codec_test.dart test/domain/detection_engine_test.dart test/core/wifi_telemetry_service_test.dart
```

## SEC-QA-03 - 2026-11-28

- **Human evidence:** `flutter test` reported 95 passed and 1 failed
  in approximately 8 seconds. Previous failures were absent.
- **Failure:** `test/core/wifi_telemetry_service_test.dart:90` expected
  `decodeRejected == true` for the oversized body. The size check exits
  the body loop, which awaits stream cancellation before the rejection
  is reported. The `Stream.value` fixture used the SDK's shared root-zone
  cancellation future, outside the fake-async pump.
- **Correction:** The oversized fixture now completes cancellation in
  the test zone. It still emits the same oversized chunk. Assertions,
  production limits, deadlines and recovery are unchanged.
- **Verification:** PENDING. Human command:
  `flutter test test/core/wifi_telemetry_service_test.dart --plain-name "oversized and unfinished bodies preserve unavailable telemetry"`.

## CP-07A - 2026-11-28

- **Status:** Frontend integrated at source. Human reports successful
  pre-integration application compilation. Final SEC-QA test suite,
  production and diagnostic APKs, and device acceptance are PENDING.
- **Frontend files:** `lib/main.dart`, `lib/frontend/`, and
  `test/frontend_presentation_test.dart`. The supplied `resqFrontend/`
  project is preserved. The old counter widget remains available to its
  existing smoke test and is outside the production entry path.
- **Functional changes:** One app-level repository with lifecycle and
  subscription disposal. Devices and Overview offer real telemetry
  connect/disconnect controls through the approved endpoint. The operator
  joins SoftAP in Android settings. Network recovery, radar presence and
  distances, alarm acknowledgement and output errors, independent optical
  contact and live readings, and historical readings are backed by state.
  History pages use both repository history reads and show storage errors.
- **UI adaptations:** Preserved the supplied theme, five navigation tabs,
  card hierarchy, app-info route, and incoming metric animations.
  Replaced BLE controls and icons with Wi-Fi guidance and actions. Added
  labeled historical readings and access to older history. Removed the
  scan pulse and the implied completion of preceding assessment steps.
- **Contract limitations:** The backend exposes no battery, RSSI, optical
  trend, actual audio playback status, persisted alarm acknowledgement
  time, or per-record history provenance after fallback. See
  `docs/FRONTEND_CONTRACT.md`. No backend defect was established or fixed.
- **Governance:** Permanent backend lock added to `AGENTS.md` and
  `.cursor/skills/resqsense-checkpoint/SKILL.md`. Scoped read-only Git
  diff showed zero changes to protected backend paths. Main has unstaged
  frontend/governance changes and the pre-existing untracked import.
  No staging, commit, or push. CP-07B remains deferred.
- **Verification:** Formatted new/changed Dart files and checked direct
  imports and call sites at source. Authored presentation regressions
  for stale and historical vitals and independent optical operation.
  Execution remains human-owned.

```powershell
flutter test test/frontend_presentation_test.dart
flutter build apk --debug -t lib/main.dart
flutter build apk --debug -t lib/main_wifi_diagnostic.dart
```

## CP-07B - 2026-11-29

- **Evidence:** Human confirmed CP-07A installed and launched. CP-07B
  implementation is source-checked. Builds, tests and screenshot comparison
  are PENDING.
- **Visual references:** `resqFrontend/stitch_resqsense_ui_ux_design_system/`
  supplied `resqsense_design_system.md` and nine `code.html` exports.
  Overview connected, disconnected and alert, Live, Assess valid and
  acquiring/poor signal, Devices, and History timeline and empty were used.
  The export did not contain separate screenshots, font files or image assets.
- **Files:** `lib/frontend/resqsense_app.dart`, seven active screens including
  shell and App Info, `theme/stitch_theme.dart`, and shared
  `widgets/stitch_instruments.dart` and `widgets/stitch_radar.dart`.
  No entry-point or dependency changes.
- **Design:** Translated the dark Tailwind palette, typography metrics,
  spacing, surface treatments, navigation, and inline SVG radar geometry
  to Flutter. The 2.4 s pulse runs only while the visible radar monitors
  and honors reduced motion. The screen shares the 150 ms control and
  220 ms alert timing. Dark is the default. Light and Auto remain available.
- **Functional constraints:** Preserved one repository, connection and
  lifecycle actions, alarm acknowledgement, independent live and historical
  readouts, device details, paged history and reload, and settings. Added
  the Stitch All/Radar/Optical filter over loaded history. The app displays
  the backend SSID and HTTP endpoint. Disconnect replaces the mock Pause
  control. Radar rings have no bearing or calibrated scale. Actual signal
  grade and persisted per-event acknowledgement are unavailable. Local
  platform sans and monospace fonts and stock Material icons substitute
  for the CDN-only fonts and Material Symbols.
- **Backend lock:** Zero checkpoint-introduced modifications. Protected
  tracked paths were clean at checkpoint entry and in the final scoped
  diff. The pre-existing untracked frontend test was preserved. The
  transient checkpoint-entry hash file did not persist across shells.
  Original exports and reference project were untouched. No Git mutations.
- **Human verification:** Build the production entry, capture all supplied
  states on device, compare them with the HTML references, and check
  large text, Light/Auto settings, reduced motion, and CP-07A controls.

```powershell
flutter build apk --debug -t lib/main.dart
```

## HW-01 - 2026-11-29

- **Status:** Protocol extraction complete. Firmware implementation BLOCKED.
  The target hardware named by the human is the SmartElex ESP32-C6 Pico,
  HLK-LD2410D and MAX30100. No firmware project, PlatformIO environment,
  verified wiring or driver versions were found in the supplied workspace.
  The project README identifies the hardware-team firmware as external.
- **Delta:** `docs/HW-01.md` records the exact decoder contract, canonical
  episode rules, hardware inputs, freshness and authentication limits,
  commands and expected verification outcomes. Updated context and plan.
  No firmware files were created or modified. No physical behavior,
  build, flashing, or hardware compatibility was verified.
- **Application lock:** Zero application file changes. A SHA-256
  manifest digest over 240 protected paths matched checkpoint entry,
  including pre-existing working-tree content. No Git mutations.

## HW-02 - 2026-11-29

- **Status:** Standalone firmware implemented at source. No build, test,
  upload or physical checks executed. The app contract remains frozen.
- **Delta:** Added `firmware/platformio.ini`, `README.md`, `.gitignore`,
  hardware/local configuration, telemetry encoder, radar parser/driver,
  MAX30100 FIFO driver and pulse estimator, cooperative SoftAP HTTP
  service, and deterministic host test source. Environment is
  `smartelex_c6_pico`, pioarduino 55.03.31-1 / Arduino-ESP32 3.3.1.
- **Source checks:** All required v1 JSON keys present. Local header is
  deliberately absent until provisioned and verified ignored. SHA-256
  manifest digest over 240 protected application paths matches entry.
- **Constraints:** GPIO proposals unverified and sensor buses opt-in.
  Optical signal thresholds are provisional. SpO2 needs a calibrated
  curve. AP requires a local passphrase. Plain HTTP retains the v1
  telemetry-authentication limitation. Human commands and primary
  references are in the firmware README. No Git mutations.

## HW-04 / HW-04R - 2026-11-29

- **Recovered:** `firmware/include/radar_ascii.h`, hardware and local
  configuration templates, and the selectable runtime in
  `firmware/src/radar.h` persisted through the disconnect. The finite
  UART probe counts binary frames and ASCII distance/OFF records and
  optionally observes OUT without using it for telemetry.
- **Completed:** Added deterministic ASCII parsing, truncation, numeric
  bounds, wraparound and JSON mapping regressions to
  `firmware/test/pure_logic.cpp`. Documented bench workflow and format
  limitations in the firmware README. Binary acquisition and rearming
  are preserved. Optical stays disabled by default.
- **Application lock:** Zero frontend/backend edits. Recomputed manifest
  digest over 240 protected paths matched the original HW-04 baseline.
- **Pending:** Human compile, tests, upload, wiring and UART format
  confirmation. Generic ASCII presence stays unclassified with null
  typed measurements and is ineligible for v1 app alerts.

## DOC-README — 2026-11-29

- **Requested:** Product-oriented public README for evaluation and
  portfolio. Vision, architecture, capabilities, engineering
  decisions, interface, reproducible setup. Experimental prototype.
  No invented tests, measurements, benchmarks or physical validation.
  Defects stay in `context.md` / this ledger. No core app or firmware
  edits.
- **Actual:** Replaced checkpoint-style `README.md` with a product
  narrative (SoftAP JSON, firmware + Flutter, Stitch field UI, setup
  commands). Added a one-line split of public vs internal docs at the
  top of `context.md` and this ledger. Implementation files untouched.
- **Verification:** Documentation-only. No analyze, tests, APK or
  hardware. PENDING human README review.
