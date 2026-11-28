# Validation plan

Acceptance matrix. Evidence must be real command output or real
hardware notes. Do not fabricate results. Engineering targets below
are targets, not measured values.

Physical SoftAP tests use OnePlus 13R and the actual ESP32. The emulator
is for non-hardware checks only. Controlled obstruction tests use
safely arranged stable materials. Never place someone under rubble.

## Matrix

### V01 Decoder correctness

- **Procedure:** `flutter test test/protocol/packet_decoder_test.dart`
- **Expected:** Canonical vectors decode; listed invalid packets fail.
- **Evidence:** `flutter test test/protocol/packet_decoder_test.dart` — 23 passed, 0 failed (2026-11-28).
- **Environment:** Host Dart/Flutter SDK.
- **Current status:** VERIFIED COMPLETE

### V02 Android permissions

- **Procedure:** Request and confirm BLE/location permissions on device.
- **Expected:** App can scan after grant.
- **Evidence:** Software path implemented; not exercised on OnePlus 13R in CP-01.
- **Environment:** OnePlus 13R.
- **Current status:** PENDING

### V03 Physical device discovery

- **Procedure:** Scan while ESP32 advertises `ResQsense-01`.
- **Expected:** Device appears in scan results.
- **Evidence:** Scan record from OnePlus 13R.
- **Environment:** OnePlus 13R + ESP32.
- **Current status:** PENDING

### V04 GATT validation

- **Procedure:** Connect and inspect service/characteristic UUIDs.
- **Expected:** Matches `protocol/specification.md`.
- **Evidence:** Human compile/run pending. Software path implemented in CP-02.
- **Environment:** OnePlus 13R + ESP32.
- **Current status:** PENDING

### V05 Real radar packets

- **Procedure:** Subscribe to RADAR_DATA; decode notifies.
- **Expected:** 20-byte version-1 RADAR_DATA packets.
- **Evidence:** Human device run pending. Subscriptions implemented in CP-02.
- **Environment:** OnePlus 13R + ESP32 + LD2410D.
- **Current status:** PENDING

### V06 Presence-to-audible-alert

- **Procedure:** Produce a valid positive radar detection.
- **Expected:** Phone plays audible alert.
- **Evidence:** Observation + logs. Software path implemented in CP-03; not executed.
- **Environment:** OnePlus 13R + ESP32.
- **Current status:** PENDING

### V07 Duplicate alarm suppression

- **Procedure:** Maintain detection without new episode.
- **Expected:** Alarm does not restart for the same episode.
- **Evidence:** Observation + episode counter logs. Software path implemented in CP-03; not executed.
- **Environment:** OnePlus 13R + ESP32.
- **Current status:** PENDING

### V08 Optical contact detection

- **Procedure:** Place sensor on accessible tissue.
- **Expected:** Contact state becomes confirmed; assessment starts.
- **Evidence:** Wi-Fi JSON optical contact + CP-04 assessment phase. Not executed.
- **Environment:** OnePlus 13R + ESP32 + MAX30100.
- **Current status:** PENDING

### V09 Valid optical measurement

- **Procedure:** Maintain confirmed contact until VALID.
- **Expected:** Non-sentinel heart rate with valid flag.
- **Evidence:** Decoded vitals.
- **Environment:** OnePlus 13R + ESP32 + MAX30100.
- **Current status:** PENDING

### V10 Invalid measurement handling

- **Procedure:** Poor contact or sensor error during assessment.
- **Expected:** Unavailable/poor/error states; no fabricated BPM/SpO2.
- **Evidence:** Decoded vitals.
- **Environment:** OnePlus 13R + ESP32 + MAX30100.
- **Current status:** PENDING

### V11 Detection retention after rotation

- **Procedure:** Alert, then rotate stick away from radar pointing.
- **Expected:** Previous detection record retained.
- **Evidence:** History/UI state.
- **Environment:** OnePlus 13R + ESP32.
- **Current status:** PENDING

### V12 Independent sensor failure

- **Procedure:** Fault or disconnect one sensor path.
- **Expected:** Other stream continues; failed stream is unhealthy.
- **Evidence:** DEVICE_STATUS + telemetry.
- **Environment:** OnePlus 13R + ESP32.
- **Current status:** PENDING

### V13 Disconnect warning

- **Procedure:** Power down or walk out of range.
- **Expected:** Recoverable disconnect indication.
- **Evidence:** App state/logs.
- **Environment:** OnePlus 13R + ESP32.
- **Current status:** PENDING

### V14 Automatic reconnection

- **Procedure:** Restore radio after drop.
- **Expected:** App reconnects without manual mode switch.
- **Evidence:** Connection logs. Software backoff implemented CP-05; not executed.
- **Environment:** OnePlus 13R + ESP32.
- **Current status:** PENDING

### V15 Stale telemetry invalidation

- **Procedure:** Stop notifies while staying connected.
- **Expected:** Streams become stale after freshness timeouts.
- **Evidence:** State timestamps.
- **Environment:** OnePlus 13R + ESP32 (or later test hook if authorized).
- **Current status:** PENDING

### V16 ESP32 reboot recovery

- **Procedure:** Reboot ESP32 during a session.
- **Expected:** New boot id; sequence tracking reset; no false replay
  of a prior acknowledged episode after same-boot reconnect rules.
- **Evidence:** DEVICE_INFO/STATUS + logs.
- **Environment:** OnePlus 13R + ESP32.
- **Current status:** PENDING

### V17 Persistent history

- **Procedure:** Record events; kill and relaunch app.
- **Expected:** History remains.
- **Evidence:** SQLite/app history. Software path implemented CP-06; not executed.
- **Environment:** OnePlus 13R.
- **Current status:** PENDING

### V18 Frontend integration

- **Procedure:** Drive UI from `RescueRepository` state only.
- **Expected:** No duplicated BLE/decode logic in widgets.
- **Evidence:** Code review + UI against live state.
- **Environment:** Host + device as applicable.
- **Current status:** PENDING

### V19 Continuous operation

- **Procedure:** Monitor for at least 30 minutes.
- **Expected:** App remains usable; no fabricated fills for gaps.
- **Evidence:** Session log.
- **Environment:** OnePlus 13R + ESP32.
- **Current status:** PENDING

### V20 Controlled obstruction and radar movement

- **Procedure:** Safely arranged stable materials; controlled motion.
- **Expected:** Documented behavior vs limitations (reflections,
  non-penetration). Not a claim of rubble performance.
- **Evidence:** Written trial notes.
- **Environment:** Lab; never actual rubble burial.
- **Current status:** PENDING

## Engineering targets (unmeasured)

- Radar output to phone alarm: preferably ≤ 500 ms
- Radar publication: approximately 5 Hz
- Vital publication: approximately 1 Hz
- Device health publication: approximately 1 Hz
- Continuous operation: at least 30 minutes
