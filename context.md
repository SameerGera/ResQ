# ResQsense — Active Execution Context

## Current checkpoint

- Checkpoint identifier: CP-02
- Authorized objective: BLE connection, GATT validation, live telemetry, typed state
- Current execution status: PARTIAL — software IMPLEMENTED; agent did not verify; Git commit not created
- Authorized implementation boundaries: no alarms, CP-03, builds, tests, analyze, or verified commit

## Completed work

- Human-owned verification policy in AGENTS.md and SKILL.md
- Shared BLE owner via RescueRepository
- BleConnectionService: connect/cancel/disconnect, GATT checks, DEVICE_INFO, boot-id vs DEVICE_STATUS, radar/vital/status notify
- RescueState freshness (radar 2s, vitals 3s, status 3s), session generation
- Diagnostic extended for connect and decoded telemetry
- sequence.dart + unexecuted sequence_test.dart
- Docs/ledger updated as PENDING verification

## Work in progress

- Human compilation, analysis, tests, and physical ESP32 session
- Phase 2 Git after human evidence and authorization

## Verification

- Agent executed: dart format on CP-02 Dart files only
- Agent did not run flutter analyze, test, build, or run
- Automated verification: PENDING
- Physical validation: PENDING
- CP-01 physical discovery: PENDING

## Blockers and limitations

- No physical ESP32 evidence yet
- SECURITY ARCHITECTURE: HUMAN REQUIREMENTS PENDING
- Discovery name match is not GATT authentication

## Git state

- Inspect at finalization. Origin must remain https://github.com/SameerGera/ResQ.git
- Working tree has uncommitted CP-02 files. Do not create a verified commit until the human supplies evidence and authorizes it.

## Resume instructions

- Do not reimplement CP-02 software unless a defect is identified
- Do not start CP-03
- Do not run builds/tests/analyze unless a new human prompt authorizes them
- Next human: commands in the CP-02 report; then authorize commit/push if evidence passes

## Canonical references

- lib/data/repositories/rescue_repository.dart
- lib/services/ble_connection_service.dart
- lib/main_ble_diagnostic.dart
- lib/core/protocol/packet_decoder.dart
- protocol/specification.md
