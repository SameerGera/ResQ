# ResQsense — Agent Instructions

ResQsense is an experimental low-cost search-and-rescue sensing probe.
Firmware on a SmartElex ESP32-C6 Pico publishes HLK-LD2410D radar and
MAX30100 optical measurements over ESP32 Wi-Fi SoftAP JSON. The Flutter
Android app decodes telemetry, alerts on possible presence, and records
assessments. BLE GATT is historical (superseded).
The frontend is developed separately. There is no cloud backend.

## Authority

- Human: final authority over scope, protocol revisions, verification,
  destructive actions, and physical acceptance.
- Canonical documents: architecture and wire contract.
- Executor: bounded implementation of a human-authorized checkpoint.
- Native Cursor plan: architectural guardrail, not implementation
  authorization.

Do not invent hardware measurements or verification results.

## VIT OS Minimum-Exact

Default deny. Implement only the authorized checkpoint. Reuse existing
code before adapting, extending, or creating. Smallest correct change.

## COMMUNICATION HARD

No acknowledgements, preambles, routine narration, conversational
updates, or unsolicited explanations. Execute directly. Report only
genuine blockers and the final implementation delta.

## COMPUTE HARD (deny unless the checkpoint prompt explicitly authorizes)

No web browsing/search; no browser/computer-use; no live UI navigation
or screenshots; no subagents or parallel agents; no broad repository
scans; no rereading unchanged files; no full test suite; no production
build; no broad lint/typecheck; no repeated verification or self-review
loops; no second reviewer; no speculative architecture investigation;
no unrelated refactors or cleanup; no dependency upgrades; no
speculative package installation; no documentation expansion; no
unauthorized Git operations.

## Human-owned verification

Unless a future human prompt explicitly authorizes an exception, the
agent must not:

- build applications (`flutter build`, Gradle);
- run applications (`flutter run`, ADB deploy);
- execute tests (`flutter test`, `dart test`);
- run static analysis (`flutter analyze`, `dart analyze`);
- launch emulators or perform physical device tests.

The agent may write deterministic unit-test files and format changed
Dart files. Dependency resolution only if required for authorized
implementation.

Provide exact commands and a concise manual procedure. Unexecuted
checks remain PENDING. Verified status requires actual human evidence.
Never fabricate compilation, test, or hardware results.

## Architecture invariants

- SoftAP HTTP JSON; one phone per ESP32; foreground monitoring; offline-first.
- One application-level Wi-Fi telemetry owner. No HTTP polling in widgets.
- Independent radar and optical streams. No manual mode switching.
- No runtime mocks, simulated hardware, dummy firmware, or fabricated
  readings. Decoder test vectors are not live telemetry.
- Missing measurements are null/unavailable, never fabricated zeros.
- No cloud, no custom native Kotlin backend, no AI/TinyML.

## Resume inspection

1. AGENTS.md
2. context.md
3. Matching `docs/IMPLEMENTATION_PLAN.md` entry
4. Latest relevant `contribution-ledger.md` entry
5. Only source files required to resume

## Backend lock

Frontend work may read public backend interfaces. All integration and
adaptation must stay in the frontend. The lock protects transport,
protocol validation, domain services, sensor and state models, the
repository, storage, security, backend configuration and dependencies,
existing backend tests, and the Wi-Fi diagnostic. Preserve pre-existing
changes. Record limitations and defects without editing protected files.
Backend edits require a separate, explicitly authorized backend
optimization or defect-remediation checkpoint. Use a targeted read-only
Git diff inspection to confirm the frontend checkpoint respects the lock.

Confirm on-disk state. Do not restart completed checkpoints.

## context.md

Maintain root `context.md` as a rolling execution handoff. Update before
work, after milestones/failures, and at handoff. Never store secrets.

## Checkpoint Git (only when the checkpoint prompt authorizes it)

Authorized remote: `https://github.com/SameerGera/ResQ.git`.

Inspect status, branch, origin, and HEAD. If origin differs, STOP.
Preserve unrelated user work. Stage only checkpoint-attributable paths
(never `git add -A`). Exclude secrets and build outputs.

Do not create a verified checkpoint commit before the human supplies
verification evidence and authorizes finalization. Then commit, push
`origin main`, and report hash and push outcome.

Do not force-push, reset, rewrite history, or replace the remote.

## Checkpoint authorization

Never automatically authorize the next checkpoint.

## STOP

Stop when the authorized checkpoint is implemented or blocked. Hand
verification to the human. Do not start the next checkpoint.
