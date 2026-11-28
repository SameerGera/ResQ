# ResQsense — Agent Instructions

ResQsense is an experimental low-cost search-and-rescue sensing probe.
Firmware on a SmartElex ESP32-C6 Pico publishes HLK-LD2410D radar and
MAX30100 optical measurements over BLE GATT. The Flutter Android app
decodes packets, alerts on possible presence, and records assessments.
The frontend is developed separately. There is no cloud backend.

## Authority

- Human: final authority over scope, protocol revisions, destructive
  actions, and physical acceptance.
- This repository's canonical documents: architecture and wire contract.
- Executor: bounded implementation of a human-authorized checkpoint.
- Firmware team: ESP32 acquisition, validity, episode counters, BLE encode.
- Frontend team: rendering and controls only.

Do not create competing sources of truth. Do not silently redefine the
wire protocol. Do not invent hardware measurements or verification.

## VIT OS Minimum-Exact

Default deny. Implement only the authorized checkpoint. Reuse existing
code before adapting, extending, or creating. Smallest correct change.
No speculative architecture, extra documentation, or future checkpoints.

## COMPUTE HARD (deny unless the checkpoint prompt explicitly authorizes)

No web browsing/search; no browser/computer-use; no live UI navigation
or screenshots; no subagents or parallel agents; no broad repository
scans; no rereading unchanged files; no full test suite; no full
production build; no broad lint/typecheck; no repeated verification or
self-review loops; no second reviewer; no speculative architecture
investigation; no unrelated refactors or cleanup; no dependency upgrades;
no speculative package installation; no documentation expansion; no Git
operations.

Local exceptions exist only when the authorized checkpoint prompt lists
them (for example SDK version check, Flutter init, `pub get`, targeted
format/analyze/tests, named documentation, protocol/decoder work).

## Architecture invariants

- BLE GATT; one phone per ESP32; foreground monitoring; offline-first.
- One application-level BLE owner. No Bluetooth subscriptions in widgets.
- Independent radar and optical streams. No manual mode switching.
- No runtime mocks, simulated hardware, dummy firmware, or fabricated
  readings. Deterministic decoder test vectors are not live telemetry.
- Missing measurements are null/unavailable, never fabricated zeros.
- No cloud, no custom native Kotlin backend, no AI/TinyML.

Wire layouts live in `protocol/specification.md` only.

## Context loading

1. Read the current authorized checkpoint prompt.
2. Consult the matching `docs/IMPLEMENTATION_PLAN.md` entry.
3. Read the latest relevant `contribution-ledger.md` entry.
4. Read only necessary architecture or protocol sections.
5. Inspect only relevant implementation files.

Never require reading all documentation on every run.

## Verification and ledger

Run only targeted checks named by the checkpoint. Record actual command
outcomes. Never invent pass results, metrics, or hardware evidence.

After implementation, update the checkpoint's plan statuses and append
an accurate `contribution-ledger.md` entry (requested vs actual files,
verification, physical status, blockers, deferred work).

Statuses: PENDING, IN PROGRESS, VERIFIED COMPLETE, PARTIAL, BLOCKED.
VERIFIED COMPLETE means authorized implementation and relevant automated
checks passed. It does not imply physical hardware validation.

## Checkpoint authorization

Never automatically authorize CP-01 or later. Human prompt is required.

## STOP

Stop when the authorized checkpoint meets acceptance or hits a genuine
blocker (missing SDK, protocol conflict, ambiguous destructive action,
missing hardware for physical claims). Do not start the next checkpoint,
polish, commit, push, or deploy.
