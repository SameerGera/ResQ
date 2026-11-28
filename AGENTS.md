# ResQsense — Agent Instructions

ResQsense is an experimental low-cost search-and-rescue sensing probe.
Firmware on a SmartElex ESP32-C6 Pico publishes HLK-LD2410D radar and
MAX30100 optical measurements over BLE GATT. The Flutter Android app
decodes packets, alerts on possible presence, and records assessments.
The frontend is developed separately. There is no cloud backend.

## Authority

- Human: final authority over scope, protocol revisions, destructive
  actions, and physical acceptance.
- Canonical documents: architecture and wire contract.
- Executor: bounded implementation of a human-authorized checkpoint.
- Native Cursor plan: architectural guardrail, not implementation
  authorization. Checkpoint prompts grant execution authority.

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
no speculative package installation; no documentation expansion; no
unauthorized Git operations.

Local exceptions exist only when the authorized checkpoint prompt lists
them.

## Architecture invariants

- BLE GATT; one phone per ESP32; foreground monitoring; offline-first.
- One application-level BLE owner. No Bluetooth subscriptions in widgets.
- Independent radar and optical streams. No manual mode switching.
- No runtime mocks, simulated hardware, dummy firmware, or fabricated
  readings. Deterministic decoder test vectors are not live telemetry.
- Missing measurements are null/unavailable, never fabricated zeros.
- No cloud, no custom native Kotlin backend, no AI/TinyML.

## Resume inspection

1. AGENTS.md
2. context.md
3. Matching `docs/IMPLEMENTATION_PLAN.md` entry
4. Latest relevant `contribution-ledger.md` entry
5. Only source files required to resume

Confirm on-disk state. Do not blindly trust a stale handoff. Do not
restart completed checkpoints or repeat verification without a concrete
reason.

## context.md

Maintain root `context.md` as a rolling execution handoff (not a second
architecture document). Update before work begins, after meaningful
milestones, after failures, before and after verification, and before
commit. Replace stale execution state. Never store secrets. Chronology
belongs in `contribution-ledger.md`.

## Checkpoint Git (only when the checkpoint prompt authorizes it)

Authorized remote: `https://github.com/SameerGera/ResQ.git`.

Inspect status, branch, origin URL, and HEAD. If origin differs, STOP.
Preserve unrelated user work. Stage only checkpoint-attributable paths
(never `git add -A`). Exclude secrets, `local.properties`, keystores,
build outputs, and IDE caches. Commit after required automated checks
with a Conventional Commit message including the checkpoint id. Push
the authorized branch. Do not force-push, reset, rewrite history,
rebase/merge unrelated history, or replace the remote. Record actual
commit hash and push outcome. Physical verification may remain pending.

## Verification and ledger

Run only targeted checks named by the checkpoint. Record actual outcomes.
Update plan statuses and append a ledger entry.

Statuses: PENDING, IN PROGRESS, VERIFIED COMPLETE, PARTIAL, BLOCKED.
VERIFIED COMPLETE does not imply physical hardware validation.

## Checkpoint authorization

Never automatically authorize the next checkpoint. Human prompt required.

## STOP

Stop when the authorized checkpoint meets acceptance or hits a genuine
blocker. Do not start the next checkpoint or polish beyond scope.
