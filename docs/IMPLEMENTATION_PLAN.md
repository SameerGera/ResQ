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
  are in `firmware/`. Flutter and the v1 contract remain frozen.
- **Verification status:** Compilation, tests, upload and physical
  UART format identification PENDING. The v1 app cannot alert on
  ASCII-only generic presence.

## CP-08 - Physical validation

- **Objective:** Documented real-hardware outcomes and limitations.
- **Scope:** Validation matrix on OnePlus 13R and actual ESP32.
- **Prerequisite:** CP-07 integration.
- **Acceptance:** Documented real-hardware test outcomes and limitations.
- **Implementation status:** PENDING
- **Automated verification status:** PENDING
- **Physical verification status:** PENDING
