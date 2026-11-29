# Implementation plan

Gated checkpoints. Do not start a checkpoint until a human prompt
authorizes it. Install dependencies only in the checkpoint that requires
them.

Status values: PENDING, IN PROGRESS, VERIFIED COMPLETE, PARTIAL, BLOCKED.

Physical verification is tracked independently of automated checks.

## CP-00 — Project intelligence and decoder

- **Objective:** Foundation so later sessions need not rediscover
  architecture or the BLE contract.
- **Scope:** Flutter Android project, AGENTS.md, checkpoint skill,
  canonical docs, protocol specification, test vectors, immutable
  packet models, strict decoder, targeted decoder tests.
- **Prerequisite:** Empty or existing dedicated ResQsense workspace;
  Flutter SDK available.
- **Acceptance:** Documents and skill exist; decoder validates the
  canonical vectors and listed invalid cases; no live BLE.
- **Implementation status:** VERIFIED COMPLETE
- **Automated verification status:** VERIFIED COMPLETE (`flutter analyze` on protocol/models/tests: no issues; `flutter test test/protocol/packet_decoder_test.dart`: 23 passed, 0 failed)
- **Physical verification status:** PENDING (not in scope)

## CP-01 — Android BLE permissions and discovery

- **Objective:** Discover the physical ESP32 from the phone.
- **Scope:** Android BLE permissions and real device scan.
- **Prerequisite:** CP-00 VERIFIED COMPLETE (automated).
- **Acceptance:** OnePlus 13R discovers the physical ESP32.
- **Implementation status:** VERIFIED COMPLETE (permissions, scan lifecycle, diagnostic entry; no GATT)
- **Automated verification status:** PARTIAL (`flutter analyze` CP-01 sources: no issues; matching tests 4 passed. Debug APK build stopped by human and left for human verification.)
- **Physical verification status:** PENDING

## CP-02 — Connection, GATT, subscriptions

- **Objective:** Real hardware packets reach the decoder.
- **Scope:** BLE connection, GATT validation, notify subscriptions.
- **Prerequisite:** CP-01 physical discovery accepted.
- **Acceptance:** Actual hardware packets reach the decoder.
- **Implementation status:** IMPLEMENTED (connection, GATT, subscriptions, repository, diagnostic). Not verified.
- **Automated verification status:** PARTIAL (human `flutter analyze`: 0 errors, 0 warnings, 3 informational `prefer_initializing_formals` later corrected in CP-03 follow-up; Android debug APK FAILED — NDK 28.2.13676358; agent did not run analyze/test/build)
- **Physical verification status:** PENDING

## CP-03 — Radar detection and alarm

- **Objective:** Presence produces a non-duplicated audible alert.
- **Scope:** Radar detection, alarm, vibration, acknowledgement,
  foreground wake lock.
- **Prerequisite:** CP-02 packets reaching decoder.
- **Acceptance:** Real radar detection triggers audible alert without
  duplicate alarm restarts.
- **Implementation status:** IMPLEMENTED (detection engine, alarm/vibration, acknowledgement, foreground wake lock, diagnostic, tests written). Not verified.
- **Automated verification status:** PENDING (human-owned; agent did not run analyze/test/build)
- **Physical verification status:** PENDING

## CP-03M — SoftAP Wi-Fi JSON transport

- **Objective:** Replace active BLE GATT with ESP32 SoftAP HTTP JSON.
- **Scope:** Provisional JSON contract, dart:io poller, JSON decoder,
  repository adaptation, BLE dependency retirement, Wi-Fi diagnostic.
- **Prerequisite:** CP-03 detection/alarm implementation.
- **Acceptance:** Validated JSON telemetry drives existing detection
  without BLE plugins. Firmware contract pending hardware agreement.
- **Implementation status:** IMPLEMENTED (software). Not verified.
- **Automated verification status:** PENDING
- **Physical verification status:** PENDING

## CP-04 — Optical contact and assessment

- **Objective:** Contact starts assessment; valid optics appear when
  available.
- **Scope:** Automatic optical contact and assessment lifecycle.
- **Prerequisite:** CP-03 alarm path.
- **Acceptance:** Actual contact initiates assessment and valid optical
  readings appear when available.
- **Implementation status:** IMPLEMENTED (automatic assessment engine, records, diagnostic). Not verified.
- **Automated verification status:** PENDING
- **Physical verification status:** PENDING

## CP-05 — Connection and sensor reliability

- **Objective:** Recover from drop, stale data, reboot, and errors.
- **Scope:** Reconnect, stale telemetry, reboot recovery, sequence
  handling, independent sensor errors.
- **Prerequisite:** CP-04 assessment lifecycle.
- **Acceptance:** Reconnect, stale telemetry, reboot recovery, sequence
  handling, and independent sensor errors behave as specified.
- **Implementation status:** IMPLEMENTED (bounded backoff, session generation, boot-id sequence reset). Not verified.
- **Automated verification status:** PENDING
- **Physical verification status:** PENDING

## CP-06 — SQLite persistence

- **Objective:** History survives process death.
- **Scope:** Local SQLite event records.
- **Prerequisite:** CP-05 reliability.
- **Acceptance:** Recorded events survive application restart.
- **Implementation status:** IMPLEMENTED (sqflite history owner, restore without alarms). Not verified.
- **Automated verification status:** PENDING
- **Physical verification status:** PENDING

## SEC-QA-01 - Backend correctness and security

- **Scope:** Review and targeted correction of the active backend through CP-06.
- **Implementation status:** Source corrections and regression cases authored.
- **Automated verification status:** PENDING. Build the Wi-Fi diagnostic.
- **Physical verification status:** PENDING. Firmware compatibility is provisional.
- **Security gates:** Firmware authentication is BLOCKED on the wire and key
  contract. Firmware rate enforcement and current dependency advisories remain
  PENDING. See `docs/SECURITY.md` for the human verification procedure.

## CP-07A - Frontend integration

- **Objective:** Separate frontend consumes real backend state.
- **Scope:** Supplied visual foundation adapted to the current Wi-Fi
  `RescueRepository` contract. Production `lib/main.dart` and independent
  `lib/main_wifi_diagnostic.dart`. Backend lock applies.
- **Prerequisite:** CP-06 persistence.
- **Acceptance:** Existing frontend consumes real backend state without
  duplicating sensor or Bluetooth logic.
- **Implementation status:** Implemented in source. Human confirmed install and launch.
- **Automated verification status:** PENDING
- **Physical verification status:** PENDING

## CP-07B - Stitch frontend implementation

- **Scope:** Native Flutter translation of nine Stitch HTML exports across
  Overview, Live, Assess, Devices, and History. Backend lock applies.
- **Implementation status:** Implemented at source.
- **Visual and device verification:** PENDING screenshot comparison and
  physical device checks on the updated presentation.

## HW-01 - Firmware protocol alignment

- **Status:** Application contract extracted. Firmware work is blocked on
  hardware-team source, the confirmed PlatformIO environment, and wiring.
- **Handoff:** `docs/HW-01.md`. Firmware and device verification are PENDING.

## HW-02 - Standalone ESP32-C6 firmware

- **Scope:** Research and implement the frozen v1 telemetry contract in
  `firmware/` with independently acquired radar and optical signals.
- **Implementation status:** Source implemented and reviewed. Firmware compile,
  host tests, upload, optical calibration and physical interoperability PENDING.
- **Handoff:** `firmware/README.md`. Flutter remains frozen.

## HW-04 / HW-04R - Radar UART compatibility

- **Implementation status:** Source complete. Selectable binary, ASCII
  and bench probe modes. Regression test source and bench instructions
  are in `firmware/`. HW-COMPAT-02 extends the v1 radar contract only
  for validated generic presence and distance.
- **Verification status:** HW-FINAL host regressions passed (six test
  functions). Pinned ESP32-C6 compilation was blocked by platform cache
  permissions and package download DNS. Upload and physical UART format
  identification were pending at HW-FINAL. The human subsequently
  confirmed physical ASCII records in the reference probe.

## HW-COMPAT-04 - Independent radar integration review

- **Source findings:** Broken binary prefixes could expose record-looking
  suffixes, and the two modes recovered differently after a truncated
  binary frame. The operational ASCII rejection count survived arbitrarily
  long gaps and could fault a stale sample. An OFF record could arm a new
  episode before the same poll applied a GPIO6 HIGH contradiction.
- **Implementation:** Shared conservative framing, freshness-driven
  handling of rejected lines, GPIO qualification before episode advancement,
  age bounds for records buffered during SoftAP startup, and separate
  distance and OFF diagnostic counters. UART startup, JSON v1,
  Flutter detection and acknowledgement, and SQLite v2 retain their interfaces.
- **Physical gate:** Verify operational serial, independent HTTP JSON and
  app delivery in sequence. Rearming requires 2 s of qualified OFF evidence.
  OFF followed by silence and GPIO6 LOW cannot establish sensor liveness.
  See the ledger for this checkpoint's verification results.

## HW-COMPAT-03R - Operational ASCII acquisition repair

- **Implementation status:** Source corrected. Operational ASCII reuses
  the reference settle and UART, retains bytes across SoftAP startup,
  and no longer latches a 2 s startup miss as a sensor fault. Positive
  generic distance is publishable for 2 s. Explicit absence stays
  qualified only while OFF records continue within 350 ms. GPIO6 HIGH
  cancels that absence. The v1 JSON contract is unchanged.
- **Verification status:** Host assertion suite exit 0 (10 functions).
  Pinned ESP32-C6 compile exit 0. Flutter analyze reported 26
  informational diagnostics. Flutter tests were skipped on human
  instruction. Debug APK build exited 0:
  `build/app/outputs/flutter-apk/app-debug.apk`.
  Physical gates A–E remain PENDING.
- **Physical gate:** Reference probe still receives distance; operational
  serial shows bytes, valid records, health and distance; HTTP JSON
  matches; the app alarms once per episode. A short OFF burst plus
  silence must not be treated as verified empty.

## HW-COMPAT-02 - Operational generic radar

- **Implementation status:** Reference-compatible operational ASCII,
  optional v1 generic presence and distance, existing alarm episodes,
  additive SQLite v2 migration, and live/history presentation.
- **Physical gate:** Verify production startup with Wi-Fi, live distance,
  one alert per episode, acknowledgement, sustained explicit OFF rearm,
  SQLite history on-device, and recovery after interrupted input.

## CP-08 - Physical validation

- **Objective:** Documented real-hardware outcomes and limitations.
- **Scope:** Validation matrix on OnePlus 13R and actual ESP32.
- **Prerequisite:** CP-07 integration.
- **Acceptance:** Documented real-hardware test outcomes and limitations.
- **Implementation status:** PENDING
- **Automated verification status:** PENDING
- **Physical verification status:** PENDING

## OPT-00 - Performance and resource assessment

**Status:** Source assessment complete. All verification below is
PENDING. Classifications are assessment outcomes. Each implementation
would need separate authorization, with the backend lock in force.

| ID | Layer | Evidence and concern | Proposed delta | Expected benefit | Regression risk | Human verification |
| --- | --- | --- | --- | --- | --- | --- |
| OPT-01 **APPROVE CANDIDATE** | Flutter frontend | Demonstrable. `lib/frontend/screens/resqsense_shell.dart` `_openAppInfo` adds a repository `StreamBuilder` while `initState` keeps feeding the retained destination's `ValueListenableBuilder`. Non-History tabs still run `_destination` and `presentRescueState` behind the opaque route. | Gate only the covered destination's telemetry-driven rebuilds on route visibility. Keep repository monitoring and App Info live. Refresh from `repo.current` when revealed. | Avoid invisible widget work and presentation allocations while App Info is open. | A stale frame on pop or missed alarm notice on return. | In Flutter DevTools, compare destination builds before and after while App Info is open. Trigger alarm, recovery, and sensor staleness while covered, then pop and confirm current values, alarm/acknowledge state, and scroll position. |
| OPT-02 **APPROVE CANDIDATE** | Flutter backend | Demonstrable. `lib/data/repositories/rescue_repository.dart` `_startFreshness` runs every 250 ms once telemetry arrives. `_refreshFreshness` usually returns the identical state, including after all streams have gone stale during prolonged foreground recovery. | Use one monotonic deadline timer for the nearest live expiry, rescheduled on updates and cleared when no deadlines remain. Preserve the inclusive 2 s radar and 3 s optical/status windows and stale-assessment transition. | Remove repeated no-op callbacks during steady telemetry and prolonged recovery. | Boundary off-by-one, overlapping timers, missed expiry during reconnect. | Fake-clock tests at the exact boundary and after it, including mixed sensor arrival, reconnect, background/resume and assessment interruption. Compare scheduler callbacks in steady state and recovery. |
| OPT-03 **APPROVE CANDIDATE** | SQLite | Demonstrable. `lib/data/history/sqlite_history_store.dart` `upsertDetection` and `upsertAssessment` each wrap a single INSERT in an explicit transaction. `lib/data/repositories/rescue_repository.dart` `_drainWrites` already serializes writes. | Use one direct atomic INSERT per write with the same conflict policy. Keep the queue, error handling and count publication. | Avoid explicit transaction begin/commit operations for each insert. | Duplicate detection/assessment replacement or failed-write behavior could regress with an incorrect port. | Count SQLite calls per write, then check duplicate IDs, interrupted writes, count updates, history restore and orderly shutdown on a real database. |
| OPT-04 **PROFILE FIRST** | Flutter frontend | Demonstrable work, unmeasured impact. `lib/frontend/widgets/stitch_radar.dart` `_RingPainter.paint` draws static rings and the animated pulse together on every sweep tick. A repaint boundary, direct repaint listenable, reduced-motion gate, `TickerMode` and controller disposal already exist. | Split the static rings from the animated paint only if raster traces show meaningful cost. Retain the exact geometry, timing and accessibility behavior. | Reduce steady redraw and paint-object allocation during an eligible visible sweep. | Additional layer overhead or mismatched ring and pulse geometry. | Compare Flutter raster timelines and screenshots with the sweep active, reduced motion enabled, and the route or tab hidden. |
| OPT-05 **PROFILE FIRST** | History | Demonstrable growth, unmeasured impact. `lib/frontend/screens/resqsense_shell.dart` `_loadHistory` retains every loaded page and rebuilds and sorts the full merged list after each load. `EventHistoryScreen.build` filters in memory but renders rows with `SliverList.builder`. `SqliteHistoryStore.detections/assessments` use indexed ordering with OFFSET. `RescueRepository._drainWrites` also issues both COUNT queries after each successful write. Engine histories and the write queue are bounded in memory. | Measure which operation dominates. If UI merge dominates, merge sorted pages incrementally with existing IDs and tie order. If COUNT/large offsets dominate, evaluate coalesced count refresh or indexed cursors separately. Preserve durable history. | Lower allocation, sort work, or SQLite calls for large histories, depending on the measured bottleneck. | Duplicate/skipped rows, stale counts, unstable order or changed scroll position. | Exercise many pages, filter/refresh, concurrent inserts, duplicate timestamps, write failures and earliest/latest records. Compare load latency, heap and SQLite calls by history size. |
| OPT-06 **PROFILE FIRST** | ESP32 loop | Demonstrable work, unmeasured impact. `firmware/src/main.cpp` `loop` calls `uptimeMs()` for optical even while `OpticalDriver::poll` immediately returns disabled. The loop also calls `HttpTelemetry::poll`, where idle nonblocking accept and pending recv/send may retry each iteration. UART reads are capped at 256 bytes/iteration, HTTP header reads at 256 bytes/iteration, and active optical I²C transactions have a 4 ms timeout. | Measure per-path loop cost and wake frequency. If material, bypass disabled optical polling at the call site or gate idle socket checks separately. Preserve active service, deadlines, rate limit, and the cooperative yield. | Reduce idle loop work if the measured costs warrant it. | Wider pauses could cause UART overflow, freshness errors, request latency or watchdog trouble. | Compare loop timing and task runtime with no client and with one 1 Hz client. Check UART backlog, worst-case request timing and watchdog resets under partial requests and heavy sensor traffic. |
| OPT-07 **DEFER** | HTTP transport | Demonstrable extra connections, unmeasured impact. `WifiTelemetryService._poll` reuses one Dart `HttpClient` and limits in-flight work, but `firmware/src/http_telemetry.cpp` `HttpTelemetry::respond/poll` advertise close and close after sending. Each successful poll therefore uses a new TCP connection. | Reconsider bounded keep-alive only if connection setup accounts for meaningful radio or latency cost. Keep one client, deadlines, cancellation, error recovery and throttling. | Eliminate repeated TCP setup if that cost is material. | Persistent clients could occupy the only serving slot or change failure behavior. | Capture connection counts and request latency at 1 Hz, then compare stalled clients, disconnects and recovery. |
| OPT-08 **PROFILE FIRST** | Distribution | Source usage only. `pubspec.yaml` lists direct `cupertino_icons` with no production Dart references found. `material_ui` is referenced by the legacy smoke widget in `lib/main.dart` and the separate diagnostic entry point. Production declares only one app asset, the alarm WAV, with no custom font families or duplicate app assets found. | Inspect actual release contents and resolved dependencies first. If savings are material and there is no transitive requirement, consider removing only the unused direct declaration. Keep the diagnostic entry and alarm asset. | Potential bundle reduction only if an unused asset is packaged. | No actual size gain, missing icon asset, or diagnostic/test breakage. | Human compares release APK size reports and contents, tests alarms and icons, and checks the independent diagnostic build. |
| OPT-09 **NO CHANGE** | Steady-state safeguards | `WifiTelemetryService._request` bounds response buffering at 16 KiB and decodes once per successful response. `RescueRepository.dispose` and `MonitoringService.setDesired/dispose` own foreground resource cleanup. `firmware/include/telemetry.h` `Snapshot/encodeSnapshot` and `HttpTelemetry` use fixed buffers and 1 Hz JSON formatting, including a private copy for partial sends, with one probe-wide throttle timestamp for one station. | Keep single polling ownership, validation and ordering, wake-lock behavior, fixed buffers and snapshot isolation. No offloading, pooling, or buffer reduction on source evidence alone. | Preserve bounded resource use and current behavior. | Buffer sharing, reduced limits, or new scheduling could invalidate or truncate telemetry. | If revisited, inspect linker map, free heap, and decoding and request timing under sustained and partial traffic. |

**Smallest useful scope:** OPT-01 alone, after a baseline build trace confirms
the covered-route work. OPT-02 and OPT-03 are independent backend candidates.
Firmware scheduling and distribution changes need profiling evidence first.

## OPT-01A - Single-statement SQLite writes

- **OPT-03:** Implemented. Each SQLite upsert awaits a single insert with
  its existing conflict policy. The repository writer and history schema
  are outside this exception.
- **OPT-01:** Deferred until a human-provided baseline trace is available.
  All other findings remain deferred. The full backend lock applies.
- **Verification:** PENDING. Run `flutter test test/data/history_codec_test.dart`.
  The suite uses an in-memory store. On Android, verify that repeat writes
  with the same detection ID preserve the first row, assessment updates
  with the same ID replace the row, and counts and saved history survive
  orderly shutdown and reopening.

## QA-01 - Final repository cleanup

- **Implementation status:** Removed the independent reference Flutter
  app from the working tree. Preserved all approved Stitch exports under
  `docs/stitch_resqsense_ui_ux_design_system/`. Fixed the two alarm-test
  callbacks and targeted frontend informational lints.
- **Verification status:** PENDING. Run `flutter analyze` and
  `flutter test test/core/alarm_service_test.dart test/frontend_presentation_test.dart`.
  Framework deprecations and backend informational lints are deferred.
