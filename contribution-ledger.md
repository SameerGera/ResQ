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

## OPT-00 - 2026-11-29

- **Status:** Bounded source assessment complete. Human reports ESP32
  flashing, SoftAP and app connectivity. Physical radar acquisition
  remains unresolved and optical acquisition stays disabled.
- **Delta:** Added the prioritized performance manifest to
  `docs/IMPLEMENTATION_PLAN.md` and a handoff to `context.md`. The smallest
  candidate is suppressing covered-route telemetry builds. Freshness
  timer and SQLite write changes require separate backend authorization.
  Firmware scheduling and bundle changes require profiling evidence.
- **Verification:** No profiling, builds, static analysis, tests or
  device checks executed. No production sources, dependencies or Git
  state changed.

## OPT-01A - 2026-11-29

- **Implemented:** OPT-03. Both SQLite upserts now await a direct insert.
  Duplicate detections still use IGNORE and assessments still use REPLACE.
  The existing queue, count refresh, schema and shutdown are untouched.
- **Deferred:** OPT-01 awaits a human baseline trace. Other findings
  remain deferred. The complete backend lock applies again.
- **Verification:** Bounded source review only. Existing in-memory
  history regression suite and real SQLite lifecycle checks are PENDING.

## QA-01 - 2026-11-29

- **Input:** Human `flutter analyze` reported 1,397 issues, predominantly
  package-resolution cascades in `resqFrontend/`.
- **Cleanup:** No active app, diagnostic, asset, script or test references
  to the independent reference app were found. The tracked reference
  tree was clean. Removed it from the working tree and retained a local
  archive of the complete tree, including ignored release artifacts.
  Copied all ten Stitch files to the docs tree and verified their hashes.
  Updated the README reference.
- **Corrections:** Two alarm test method handlers now explicitly return
  null on their successful paths. Updated null-aware collection syntax,
  braces and redundant theme imports in the frontend.
- **Deferred:** Existing framework deprecations and backend informational
  lints. Superseded frontend widgets and their legacy theme remain
  cleanup candidates. The approved Stitch variants are retained.
- **Verification:** Source inspection only. Analyzer and regression
  reruns are PENDING. No backend production or firmware edits.

## REL-02 - 2026-11-29

- **Status:** Source publication authorized and blocked. Origin matched
  `https://github.com/SameerGera/ResQ.git`. Local `main` and the cached
  `origin/main` both pointed to `35e3a85`. Fetch could not write
  `.git/FETCH_HEAD`, and the remote query failed to resolve `github.com`.
  The live remote tip and fast-forward eligibility are unconfirmed.
- **Release scope:** The Android manifest already specifies launcher label
  `ResQ`. The working tree contains the pre-existing MVP changes and
  reference-app cleanup. REL-02 updated this ledger and `context.md`.
- **Hygiene:** Targeted index and nonignored worktree path and content
  checks found no credential or generated artifact candidates. Relevant
  sensitive filenames were absent from reachable local Git history.
  Ignore rules cover the firmware credential header, local Android
  configuration, Python environment, and firmware and Flutter outputs.
- **Evidence:** Human-approved frontend. Latest human static analysis
  reported 0 errors, 0 warnings, and 26 informational diagnostics. Final
  regression, Android and firmware builds, and physical validation are
  PENDING. No staging, commit, push, release tag, or binary upload occurred.

## REL-02R - 2026-11-29

- **Synchronization:** Local `main`, cached `origin/main`, and the matching
  local `FETCH_HEAD` record point to `35e3a85`. The managed fetch again failed
  with a write denial for `.git/FETCH_HEAD`, and the live remote query failed
  to resolve `github.com`. No staging, commit, or push occurred.
- **Release paths:** All 155 tracked deletions belong to the obsolete
  `resqFrontend/` tree. The ten Stitch exports are present in docs.
  The newly untracked `firmware.zip` is outside the staging list and remains
  on disk. Reused REL-02 credential and artifact checks and confirmed the
  exclusion rules and intended release path list. No implementation edits.
- **Handoff:** Fetch and confirm fast-forward eligibility from unrestricted
  PowerShell before staging. Final regression, build, and physical
  verification remain PENDING.

## HW-DEBUG-01 - 2026-11-29

- **RD-01 — NO DEFECT FOUND.** `firmware/include/local_config.h` sets
  `config.radarWiringConfirmed` true. `HardwareConfig` supplies binary,
  RX18, TX19, 115200 baud, OUT disabled. The example and default flag
  are false. `firmware/platformio.ini` selects `smartelex_c6_pico`, Arduino
  `esp32-c6-devkitc-1`, pioarduino 55.03.31-1. `RadarDriver::reading`
  publishes unknown (255) when disabled, except for a prior setup error.
  High confidence in source settings. Confirm the flashed enable flag
  with the startup line and flashed mode/pins/baud with flash provenance.
  No source correction indicated if it matches the verified installation.
- **RD-02 — PROTOCOL COMPATIBILITY ISSUE.** `RadarDriver::poll`,
  `RadarFrameParser::push`, and `asciiRadarReading` select and interpret
  different formats. The hardware-team sketch cited in `firmware/README.md`
  reads ASCII at 115200; binary mode expects typed framed reports. Pure
  ASCII normally cannot satisfy binary startup. Correctly selected ASCII
  distance is healthy with unknown target and null typed readings, and
  `OFF` is a healthy no-target sample. No typed alarm is possible from an
  ASCII distance. High confidence in mapping, unknown module output.
  Confirm with a compatible passive capture or the bounded probe; select
  only the observed format. Sparse reports can become stale after 350 ms.
- **RD-03 — SUSPECTED HARDWARE ISSUE.** `RadarDriver::begin` and
  `HardwareConfig::radarRx` expect radar TX to reach GPIO18 with common
  ground and compatible UART levels. The documented team sketch used GPIO4/5;
  its proposed I2C GPIO18/19 also overlaps production UART1. Those records
  do not establish physical assignments. Low confidence in a physical
  cause from warmth alone. Measure the revision-appropriate supply under
  load and compare signals at radar TX and ESP RX; correct only the
  confirmed supply, ground, level or routing discrepancy.
- **RD-04 — REQUIRES RUNTIME EVIDENCE.** `firmware/src/main.cpp` `setup`
  starts networking then the sensor drivers. `loop` polls radar before
  publishing once per second. `RadarDriver::begin` requests a 512-byte RX
  buffer before opening UART1 at 8N1. Buffer setup failure gives a
  nonrecovering error for that boot. `poll` consumes up to 256 bytes per
  iteration. Startup is initializing (0), then error (2) after two seconds
  without a valid record or earlier for a recognized malformed record.
  The bounded binary parser syncs to the header and validates length,
  mode, target, and end markers. The bounded ASCII parser rejects malformed
  or truncated records. First or subsequent valid records restore OK (1)
  while polling is active. Loss after OK yields stale (3) after 350 ms.
  `invalidate` drops the typed sample and resets continuous absence while
  preserving the binary episode. `pollProbe` counts bytes and both formats
  for ten seconds, prints a summary, and stops UART. Source confidence
  high; setup failure versus absent/malformed bytes is unverified.
  Check logs and probe counts. If valid signals reach the configured pin
  while acquisition still fails, expose UART startup and parser counters
  in a separately authorized firmware diagnostic.
- **RD-05 — NO DEFECT FOUND.** `encodeSnapshot` and
  `HttpTelemetry::handleRequest` serve v1 with uint16 sequence, a 32-hex
  boot ID, nonnegative millisecond uptime, integer health and target enums,
  uint32 episode, and typed distance/energy integers or null. These match
  `JsonTelemetryDecoder.decode`, `_radar` and the sensor enums. A valid
  unavailable radar section preserves its health independently of optical.
  `WifiTelemetryService._accept` drops duplicate/obsolete documents.
  `RescueRepository._onLink` stores fresh device status even when clearing
  unavailable radar readings. `_refreshFreshness` uses monotonic receipt
  time and 2 s radar / 3 s status limits. High source confidence. Verify
  actual replies advance with stable boot ID; scope a contract correction
  only if captured output or runtime handling differs.
- **RD-06 — NO DEFECT FOUND.** `presentRescueState` maps fresh error
  status through `_health` and `RadarInstrument.build` shows it when no
  target is displayed. Initializing and disabled/unknown targets use
  unavailable on the connected radar panel; stale and offline have their
  own labels. A retained fresh error takes precedence during reconnect.
  High source confidence. Compare the live label with HTTP from the same
  boot and production APK. No presentation correction indicated.
- **Execution:** Human confirms prior build, flashing, SoftAP and app
  connectivity. No hardware readings, serial output, HTTP captures, builds,
  tests, analysis, flashing, or Git mutations were produced by this audit.
  Production implementation modifications: 0. Publishing remains paused.

## HW-DEBUG-02 - 2026-11-29

- **LD-D01 — Documented compatibility issue.**
  `firmware/include/radar_frame.h` `RadarFrameParser::push` previously
  accepted only 13- and 35-byte payloads. Hi-Link LD2410D v1.01 §1.3.2
  Table 12 describes arrays through their reported maximum gates. §1.2.3
  gives a configured gate range of 2–8. Accept shorter engineering
  payloads only when the bounds and `19 + movingGate + stationaryGate`
  length agree. Preserve the previously supported 35-byte shape and
  existing type, target, marker and footer checks. The documented frames
  use little-endian lengths and distances. The normal sample sets
  stationary target while its only nonzero distance occupies the moving
  slot. The engineering sample sets both targets while stationary
  distance is zero. Treat both as unknown stationary distance without
  changing target or relabeling a field. Short layouts are derived
  from the tables; their occurrence on the installed unit is unverified.
  Regression risk is accepting out-of-format short payloads, bounded by
  field and framing checks. Run the vendor and synthetic host fixtures.
  [Hi-Link protocol v1.01](https://www.rajguruelectronics.com/Product/33426/190126150232.01.pdf)
- **LD-D02 — Confirmed parser recovery defect.**
  `RadarFrameParser::push` waited for the whole declared frame before
  examining the type and AA marker. An impossible long candidate followed
  by a complete basic report could retain that report until more bytes
  arrived. Check the type and marker as soon as both arrive. Gate/length
  mismatches in shorter engineering reports are removed as soon as
  their gate bytes arrive. This keeps the 45-byte maximum and bytewise
  resynchronization. Verify the malformed-prefix and concatenated-frame
  fixtures in `firmware/test/pure_logic.cpp` `testLd2410dReports`.
- **LD-D03 — Confirmed startup handling gap.**
  `firmware/src/radar.h` `RadarDriver::begin` treated the void UART
  begin call as successful and could report a parser timeout after
  driver installation failed. Verify the installed-driver predicate
  before enabling polling. Retain the pre-begin 512-byte buffer request
  and its returned-size check. ESP32-C6 UART1 and hardware USB CDC
  logging are separate. Inspected local Arduino-ESP32 3.3.0 and upstream
  source for these APIs; the exact pinned 3.3.1 source was inaccessible.
  Compatibility with the pin is pending the human firmware build.
  Confirm the UART readiness line on the pinned image.
  [Arduino-ESP32 HardwareSerial](https://github.com/espressif/arduino-esp32/blob/master/cores/esp32/HardwareSerial.cpp)
- **LD-D04 — Defensive diagnostics.** `RadarDriver::begin`, `poll`,
  `invalidate` and `pollProbe` add a bounded UART outcome, first startup
  result and probe parser-rejection counts. The startup timeout is
  evaluated after the current bounded read so a complete queued sample
  can resolve startup in that iteration. The 2 s and 350 ms thresholds,
  unsigned wraparound arithmetic, valid-record recovery and episode
  rearm rules stay in place. Compare startup results and probe counts
  with HTTP health. ASCII report cadence is unverified; sparse reports
  may still expire. Production does not log per record.
- **LD-D05 — ASCII and selection.** `firmware/include/radar_ascii.h`
  `RadarAsciiParser::push` and `finish` already handle exact LF/CRLF
  `OFF` and decimal `distance:<cm>` (1–65534), split and consecutive
  lines, malformed/oversized input, and recovery at the next boundary.
  Existing regression sources cover these invariants. The independent
  report describes text at 115200, and the manufacturer describes binary
  at 115200. Neither establishes this module's output. Automatic selection
  is deferred: independently feeding both parsers or counting ASCII
  matches can credit exact text fragments inside binary packets;
  production selection would need proven ownership of frame boundaries
  and real mixed/noisy captures. The bench probe publishes unavailable.
  [LD2410D field report](https://github.com/esphome/esphome/issues/16370)
- **LD-D06 — Deferred application-contract boundary.** A future authorized
  extension can add optional `radar.genericPresence` and
  `radar.genericDistanceCm` while keeping positive ASCII `target=255`.
  `OFF` remains target 0 plus explicit generic absence. Add data in
  `firmware/include/radar_ascii.h` and `telemetry.h`, and feed the episode
  lifecycle from `firmware/src/radar.h`. Old clients ignore the new
  keys and keep the current unavailable result for generic presence.
  New handling would touch `docs/HW-01.md`,
  `lib/core/protocol/wifi_transport.dart`, `json_telemetry_decoder.dart`
  in that directory, `lib/data/models/sensor_packets.dart`,
  `lib/data/repositories/rescue_repository.dart`,
  `lib/domain/detection_engine.dart`, and
  `lib/frontend/contracts/backend_presentation.dart` and
  `presentation_state.dart` for generic distance, rendered in
  `lib/frontend/widgets/stitch_radar.dart`. Scope the existing detection
  engine to healthy, fresh, explicitly present generic readings with
  unknown classification; retain typed precedence and the existing alarm
  service. Reuse one episode/deduplication stream per boot and require
  sustained healthy OFF before rearming. Verify legacy payloads, typed
  and generic precedence, separate distance ranges, invalid or stale
  input, one alarm per episode, OFF rearm, and reconnect/reboot dedup.
- **Execution:** Authored tests only. No build, host test, serial monitor,
  flashing, static analysis, application change, local configuration
  change, or Git operation occurred. Physical acquisition remains
  unverified. Locks restored and publication paused.

## HW-FINAL - 2026-11-29

- **Status: PARTIAL.** Preserved the HW-DEBUG-02 UART startup and binary
  parser corrections. No on-device execution. The 512-byte RX buffer
  request remains before UART1 start, with the installed-driver check
  afterward. USB CDC logging stays separate. The 256-byte poll budget,
  2 s startup deadline, 350 ms radar expiry, wrap-safe elapsed checks,
  and 1 Hz snapshot cadence remain. New snapshots read sensor health and
  age; repeating an HTTP snapshot does not advance sequence freshness.
  Actual ASCII and binary reporting cadence is unverified.
- **HF-01 — Confirmed parser defect.** `RadarAsciiParser::push` treated a
  binary payload newline as an ASCII record boundary, allowing complete
  text-like byte runs inside an LD2410D engineering report to masquerade
  as positive or absence records. The parser now quarantines recognized
  binary report envelopes using the shared header and bounded length,
  and clears a truncated quarantine after the existing 100 ms input gap.
  It reports a recognized binary header as a rejection. Maximum quarantine
  without an input gap is 45 bytes. This can discard nearby text after a
  corrupted header/length until the bounded skip expires. Exact text
  fragments whose binary framing was lost are indistinguishable from
  text records in isolation, so select ASCII only after identifying the
  module's output. The change does not perform protocol selection.
  Regression `testRadarAscii` uses a synthetic engineering envelope
  containing both ASCII forms and checks recovery at its end and after
  truncation. The published LD2410D fixtures and prior recovery tests remain.
- **External review:** SoftAP `ResQsense-01`, `/telemetry`, 1 Hz app
  polling, app-compatible v1 JSON, explicit ASCII acquisition, and error
  status with null measurements when enabled optical hardware fails are
  already implemented. Reject inferred movement, uncalibrated SpO2, a
  hardcoded password, fabricated production telemetry, and replacing
  `main.cpp`. Hardware health and calibration gates stay in force.
- **HF-02 — Generic-presence contract blocker.**
  `JsonTelemetryDecoder._radar` reads named keys, so legacy clients would
  ignore optional additions. The current decoder maps healthy unknown
  target to unavailable, the repository clears that reading, and
  `DetectionEngine` admits only typed targets. `HistoryCodec`,
  `DetectionEvent` and the SQLite detection table can retain an unknown
  target but have no generic-distance field. Preserving the actual
  distance durably would require a schema change or a separate durable
  store. The complete integration was stopped at that boundary. No
  values were put in typed slots and no contract or app code was changed.
- **Automated evidence:** In `firmware/`, the documented
  `g++ -std=c++17 -Iinclude test/pure_logic.cpp` command compiled with
  installed MinGW and its assertion executable exited 0. Six test
  functions passed, zero failed or skipped. No Flutter verification was
  applicable. The exact pinned command
  `& .\.venv\Scripts\python.exe -m platformio run -e smartelex_c6_pico`
  exited 1 before compilation on `.platformio/platforms.lock`.
  One retry using a writable temporary PlatformIO core and the exact
  cached platform exited 1 because GitHub DNS blocked retrieval of
  Arduino-ESP32 3.3.1 and esp_install. Its isolated setup also reported
  missing certifi. No compiler diagnostics, RAM/flash size, or new image.
  Presence of an older `.pio/build/smartelex_c6_pico/firmware.bin` is not
  verification evidence.
- **Scope and handoff:** Edited only `firmware/include/radar_ascii.h`,
  `firmware/include/radar_frame.h`, `firmware/test/pure_logic.cpp` and
  checkpoint records. The entry hash manifest stored in process-local
  temporary storage was unavailable to the later shell, so independent
  byte-for-byte baseline comparison is unverified. Keep local pins and
  credentials. Use probe first if the format is unknown, then select the
  observed format and verify startup, no-target, presence, interruption,
  recovery, and optical unavailable/null semantics. No upload, Git
  mutation, or publication. Implementation and verification locks restored.

## HW-DEBUG-03 - 2026-11-29

- **Input:** Human reports the HW-FINAL image compiled and uploaded at
  14.0% RAM and 77.9% flash. Operational radar still reported error.
  Subsequent probe upload succeeded but COM3 at 115200 was silent. These
  observations concern earlier images, and the physical wiring is unverified.
- **Confirmed source causes:** `RadarDriver::pollProbe` logged once at
  ten seconds, shut down UART1, and never emitted again. `poll` also
  returned before probe dispatch on failed initialization. Startup messages
  can precede monitor attachment. The configured USB mode and CDC-on-boot
  flags select hardware USB Serial/JTAG `Serial`; the radar uses `Serial1`.
  Local Arduino-ESP32 3.3.0 source confirmed the hardware CDC mapping and
  TX API. Exact 3.3.1 build and runtime COM-port confirmation remain pending.
- **Correction:** `main.cpp` sets a probe-only 512-byte CDC TX ring and
  zero TX timeout, then retains `Serial.begin(115200)`. `RadarDriver`
  dispatches probe reporting even if UART acquisition is disabled or
  failed, retains its 256-byte per-loop read budget, and writes only
  when the whole line fits the CDC TX queue. `RadarProbe` supplies
  64-bit uptime and counters, ages, initialization outcome, probe health
  and reason, optional OUT observation and the first 16 observed bytes.
  The malformed count is parser rejection events across both formats.
  Probe results do not enter operational radar telemetry or alarms.
- **Configuration:** `hardware_config.h` includes the present
  `local_config.h`. Relevant fields match the human's settings. With
  optical disabled, `OpticalDriver::begin` returns before arming its
  retry state and `poll` returns before I2C. No changes to configuration,
  credentials, optical, parsers, HTTP/JSON, or Flutter.
- **Verification:** Existing MinGW C++17 host compile and assertion binary
  both exited 0. Seven test functions passed, including timing beyond ten
  seconds, zero input, UART outcomes, rejection counts, stale/valid
  recovery and bounded hex. Pinned PlatformIO command exited 1 at
  `.platformio/platforms.lock` permission denial before compilation.
  No new ESP32 artifact, flashing or Git operation.

## HW-FIX-02 - 2026-11-29

- **Evidence:** Human reports UART1 ready at GPIO18/19 and zero received
  bytes. The actual harness was reported as D4/D5/D6, matching the team's
  RX4/TX5 and OUT6 sketch. The local header has RX4/TX5, 115200 baud,
  probe active, radar enabled, optical disabled, and OUT unconfigured.
- **Cause and correction:** The enabled-radar assertion delegated both
  UART pins to `availableHeaderGpio`, which excludes the straps. The
  unchanged general allowlist and new `validRadarPins` admit exactly
  RX4/TX5 when `radarGpio45StrapsConfirmed` is explicitly true. Other
  UART combinations, OUT and I2C gain no new pins. Baud, uniqueness,
  flash/USB exclusion, and cross-peripheral checks remain in force.
- **Hardware gate:** The SmartElex Pico pinout identifies MTMS as GPIO4,
  MTDI as GPIO5 and MTCK as GPIO6. Espressif documents MTMS/MTDI as
  SDIO timing straps, a 3 ms hold after CHIP_PU rises, and regular I/O
  after sampling. The assembled signal levels and reset behavior were
  not verified. The local file remains unedited and the opt-in off.
  [SmartElex board pinout](https://robu-prod-media.s3.ap-south-1.amazonaws.com/uploads/2025/10/SmartElex-ESP32-C6-Mini-1-N4-Pico-Development-Board-1.pdf)
  [Espressif ESP32-C6 datasheet](https://documentation.espressif.com/esp32-c6_datasheet_en.html)
- **Verification:** The MinGW C++17 host suite compiled and ran with exit
  0, seven test functions, and compile-time pin-policy cases, using a
  temporary credential-free, opted-in header. A syntax-only compile
  against the actual unconfirmed header exited 1 at the expected assertion.
  The pinned PlatformIO run exited 1 at `.platformio/platforms.lock`
  permissions before compilation. No flashing, parser changes, Flutter
  changes, or Git operations.

## HW-COMPAT-01 - 2026-11-29

- **Reference and evidence:** Compared against the human-supplied sketch
  behavior. Its previous success is human-reported. The new UART capture
  had thousands of bytes and an incomplete `Error: flashDat` prefix,
  then zero bytes on later runs. OUT6 was LOW and USB disconnected once.
  No valid measurements or complete sensor error were captured.
- **Differential:** Both paths use Arduino's `Serial1`, same UART1 pin
  route and 115200 8N1 in the assembled configuration, and passive reads
  without command writes. USB `Serial` is separate. The standard ResQ
  path starts Wi-Fi first, requests a 512-byte RX buffer, and reads up
  to 256 bytes per loop before optical and HTTP work. It polls optical
  after radar; optical is disabled and its default pins are GPIO6/7.
  The reference waits 2 s, uses default RX buffering, initializes UART
  and OUT before optical/Wi-Fi, uses I2C18/19, polls optical first when
  available, and exposes a distinct endpoint/schema. Strapping conditions
  are sampled before firmware startup; the added delay cannot alter them.
- **Confirmed gap and correction:** Standard probe used high-impedance
  `INPUT` and only latched whether either OUT level was seen. It could
  not reproduce the reference pull-down or report a complete error line.
  A default-off, configuration-checked reference profile waits 2 s
  without blocking, opens UART1 with default RX buffer, sets OUT6
  `INPUT_PULLDOWN`, and starts the existing AP afterward unless isolated.
  OUT duration, transitions, 2 s HIGH/5 s LOW confirmation, the 2 s ASCII
  distance age, and bounded printable lines are diagnostics only. The
  two-second startup delay is an experiment, not a diagnosed production fix.
- **Scope:** No local config, parser, endpoint, credentials, operational
  detection, optical implementation or Flutter changes. Generic OUT
  cannot represent a moving or stationary target in the existing JSON
  contract or enter existing typed detection/persistence faithfully.
- **Verification:** Existing MinGW host compilation and test executable
  exited 0, with eight test functions. The new regression covers startup
  status, complete CRLF error capture, distance expiry, control byte
  filtering, truncation, and OUT confirmation/release boundaries.
  Pinned ESP32-C6 build exited 1 at `.platformio/platforms.lock`
  permission denial before compiling. No flash or Git operation.

## HW-COMPAT-02 - 2026-11-29

- **Status: PARTIAL.** Human captured 42 and 36 valid physical ASCII
  records respectively, with zero malformed candidates or binary
  frames and positive diagnostic OUT. Wi-Fi was intended in the
  second run. Operational Wi-Fi coexistence and acceptance remain pending.
- **Firmware:** `radarReferenceAscii` reuses the reference startup
  sequence with `RadarProtocol::ascii`, both reference probe flags false,
  2 s nonblocking settle, default UART buffer, OUT6 pull-down when
  enabled, UART before Wi-Fi, and optical disabled. Local credentials
  and configuration are untouched. Valid ASCII distances and OFF share
  the existing boot-scoped episode counter and 2 s healthy rearm.
  The 350 ms UART stale cutoff remains. Probe and OUT diagnostics
  cannot enter the production detection path.
- **Contract and user experience:** JSON v1 carries the optional paired
  generic presence/distance fields. The decoder keeps absent, unknown,
  explicit false and explicit true distinct and rejects contradictory
  fields without disabling valid optical data. The previous decoder
  ignored the new keys and treated a positive unknown target as
  unavailable. Fresh generic readings use the existing repository,
  alarm and history path. Radar and history show measured distance
  separately with an unclassified target. No motion or energy is inferred.
- **Persistence:** SQLite v2 transactionally adds nullable
  `generic_presence` and `generic_distance_cm` columns. The legacy
  schema, IDs, typed data, indices, history order and upserts are
  preserved. Prior unknown detections keep null generic fields.
- **Verified:** Existing C++17 host build and suite exited 0, eight test
  functions. Credential-free operational configuration syntax check
  exited 0. The Python SQLite migration regression exited 0, one test,
  exercising the actual migration SQL against v1 rows. Android's
  sqflite migration callback remains unverified. Standalone installed
  Dart analyzer exited 0 with 0 errors, 0 warnings and 26 infos.
- **Blocked:** Pinned PlatformIO exited 1 at `platforms.lock` before
  compilation, with no RAM/flash result or fresh image. Flutter
  launcher and installed-cache attempts were blocked by SDK permissions.
  The isolated installed-SDK test invocation exited -1073741816 after
  0 tests ran and 11 suites failed to load on loopback socket error 10057.
  Flutter analyze through the isolated SDK also could not list an SDK
  template directory. The debug APK build reached Gradle with the
  installed JDK, then Gradle exited 1 on its wrapper lock. Flutter
  reported -1073741816. The existing APK predated this checkpoint.
- **Handoff:** No device flashing or installation, dependency changes,
  Git mutation, or publishing. Source and automated verification locks
  restored. Operational acceptance requires real JSON, fresh live
  distance and alarms, acknowledgement, OFF rearm, on-device persisted
  history, and sensor interruption/recovery.

## HW-COMPAT-03 - 2026-11-29

- **Differential:** Both reference modes used the same UART and OUT setup,
  settle interval and loop pacing. When AP startup was enabled, both
  initialized it synchronously before their first UART read. Probe
  could run with Wi-Fi off and counted bytes using its mixed-format
  observer. Operational mode used its own identical-size read budget,
  called the strict ASCII parser separately with `millis`, recorded
  health/episodes, and had a 2 s startup deadline. Probe used uptime
  for its parser timestamp. No FIFO flush, double read, or separate
  ASCII reset was found. Operational staleness reset only the binary
  parser; ASCII handles inter-byte interruption internally.
- **Failure mechanism:** The old label is reached when initialization
  survives the read pass for two wall-clock seconds without a valid
  record. A parser rejection goes directly to the error state with a
  different initial reason. AP startup time was charged to that window
  while UART servicing was paused. The previous log proves no accepted
  record by the deadline; UART silence, incomplete lines, sensor
  startup behavior and the actual time spent starting Wi-Fi on that
  boot are not established. The timeout never disabled the UART.
- **Correction:** Share the read budget and validated ASCII parser call,
  pass each operational parse result to diagnostic counters without
  consuming the UART again, and keep probe output isolated from the
  operational sample. Both reference modes get a read pass before
  optional AP startup and a fresh pending window afterward. This does
  not refresh an existing sample, erase an error, or alter the timeout
  constant. Add opt-in operational counters, phase, Wi-Fi status,
  printable lines, OUT, health/reason, generic distance and episode.
- **Rearm boundary:** The reported three OFF lines, then more than 27 s
  without a valid record, cannot meet two seconds of fresh explicit
  UART absence. Once stale, low OUT and silence provide no validated
  evidence of healthy absence. A continuing episode remains deduplicated.
- **Verification:** Existing MinGW C++17 host build and executable
  exited 0, nine test functions. The added case checks startup
  observation, zero bytes, incomplete/malformed input, subsequent valid
  ASCII, bounded reporting and stale diagnostic values. Pinned
  `smartelex_c6_pico` exited 1 before compilation because
  `.platformio/platforms.lock` was unwritable. No retries, flashing,
  local config changes, parser edits, Flutter changes, or Git operations.

## HW-COMPAT-03R - 2026-11-29

- **Status:** VERIFIED SOFTWARE — PHYSICAL VALIDATION PENDING.
  Flutter tests skipped by human instruction after an interrupted run
  with no final count. That run is not a pass or a fail.
- **History:** BLE typed radar could not consume the module's ASCII
  stream. HW-COMPAT-01 added the reference probe that the human used
  to capture real `distance:` records. HW-COMPAT-02 published those
  records as generic presence but kept a 350 ms expiry and a 2 s
  startup fault. Probe mode never applied that fault, so diagnostic
  captures could succeed while operational mode logged
  `no-valid-record-in-2s` and the 1 Hz JSON missed a short-lived sample.
- **Corrections:** `RadarSession` owns operational ASCII health.
  Startup silence becomes health 255 and acquisition continues. One
  rejected line does not fault the sensor; eight consecutive rejected
  lines do. Positive distance remains publishable for 2 s. OFF remains
  qualified only across gaps under 350 ms, including a poll with no new
  byte while the last OFF is still inside that gap. A longer gap
  interrupts rearm. GPIO6 HIGH clears published absence and does not
  create a distance. UART1 requests a 4096-byte RX buffer, including
  the reference path, and the loop drains it immediately after SoftAP
  returns. Diagnostics stay opt-in and off the alarm path.
- **Rejected:** The ASCII parser does not permanently poison the record
  after a delimiter. A stalled partial waits for a newline before the
  next record is trusted. Wi-Fi is not established as the physical
  cause of UART silence.
- **Flutter:** No source defect found in generic decode, detection,
  alarm dedup, or SQLite v2. No application edit. JSON field names
  unchanged. Endpoint remains `http://192.168.4.1/telemetry`.
- **Verification:** `g++ -std=c++17 -Iinclude test/pure_logic.cpp`
  then the temp executable, exit 0, 10 functions, 0 assertion failures.
  `& .\.venv\Scripts\python.exe -m platformio run -e smartelex_c6_pico`
  exit 0. RAM 46300/327680 (14.1%). Flash 1022774/1310720 (78.0%).
  `flutter analyze` exit 1 with 26 informational diagnostics and no
  error or warning lines in the captured log. Flutter test was skipped
  on human instruction. `flutter build apk --debug -t lib/main.dart`
  exited 0 in 22.9 s. Artifact:
  `build/app/outputs/flutter-apk/app-debug.apk`. Gradle warned that
  device_info_plus, package_info_plus, and wakelock_plus still apply
  the Kotlin Gradle Plugin.
  `local_config.h` untouched. No flash, install, or Git mutation.
- **Limitation:** Three OFF records and then silence cannot prove two
  seconds of live absence. GPIO6 LOW with no UART matches both an empty
  room and a disconnected sensor. Do not publish that as healthy absence.
- **COM3 follow-up:** The flashed image printed `Radar fault: persistent-invalid-ascii` with no distance line. A line longer than 15 characters was counted twice, and boot text could fault the sensor before any measurement. Overlong input now counts once, at its newline. Health stays unknown until a valid record; the first rejected line is printed as `Radar rejected: [...]`. Host suite exit 0. Pinned compile exit 0, RAM 46316/327680, flash 1022954/1310720. Not flashed.

## HW-COMPAT-04 - 2026-11-29

- **Status:** PARTIAL. Physical probe evidence is historical. The COM3
  `distance:0` rejection establishes that UART text reached the parser.
  The prior eight-rejection fault was reachable after an accepted record,
  and could accumulate across arbitrarily long gaps. The capture does
  not establish the sensor-side meaning of zero or Wi-Fi interference.
- **Baseline:** Both reference configurations already used Serial1,
  115200 8N1, the same 4096-byte RX buffer, OUT6 pull-down and 2 s settle.
  Both read before and immediately after synchronous SoftAP startup when
  enabled. The probe remained isolated from operational detection.
- **Firmware:** Shared parser framing preserves the LF boundary after
  partial binary headers and stalled frames. A matching binary length
  and footer define a trusted end of the envelope. Rejected lines never
  refresh a reading or create absence. Unavailable data retains its
  freshness-based state and diagnostic reason. Queued startup records
  use the conservative maximum age since UART opened. Contradictory
  OFF and HIGH are rejected before they can rearm an episode. Diagnostics
  show separate distance and OFF counts and the state used by JSON.
- **Integration:** Live generic distance, firmware episode IDs, alarm
  acknowledgement, and SQLite v2 passed source review. The full Flutter
  suite initially stalled in the synthetic repository disposal. Mocked
  vibration and wakelock channels and completed teardown in `runAsync`.
  Production Flutter, JSON v1 and SQLite schema files received no edits.
- **Verification:** `g++ -std=c++17 -Wall -Wextra -Iinclude test/pure_logic.cpp`
  and its executable exited 0, 10 test functions. Tests exercise malformed
  binary headers/footers, framing recovery, timer wraparound, repeated
  `distance:0`, buffered age, stale recovery, and contradiction at rearm.
  The Python SQLite migration test exited 0, one test. `flutter test
  --no-pub --reporter expanded` exited 0 with 105 passed and 0 failed.
  `flutter analyze --no-pub lib test` reported 0 errors, 0 warnings and
  26 infos, with managed launcher exit -1073741816. Installed `dart analyze`
  exited 0 with the same diagnostic counts. The final targeted Dart analysis
  of the changed Flutter integration test exited 0 with no diagnostics.
- **Build blockers:** The standard pinned PlatformIO command exited 1
  at `platforms.lock`. Writable cache attempts hit uv/esptool setup and
  Windows child-process execution failures. No current firmware image
  or RAM/flash figures. `flutter build apk --debug --no-pub -t lib/main.dart`
  reached Gradle, which exited 1 at the wrapper distribution lock. Flutter
  returned -1073741816. The existing APK predates this checkpoint.
- **Handoff:** Keep operational ASCII, reference startup, OUT6, and
  optical disabled. Enable startup diagnostics and compare positive
  `distance_records`, the live generic sample and episode with HTTP,
  live UI, alarm acknowledgement and history. OFF gaps under 350 ms for
  2 s can rearm. Silence or GPIO6 LOW cannot prove continued absence.
  Operational Wi-Fi coexistence and real-sensor recovery remain pending.
  Local firmware config and credentials preserved. No flash, installation,
  dependency change or Git mutation. Locks restored. Publishing paused.
