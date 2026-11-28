---
name: resqsense-checkpoint
description: Execute a human-authorized ResQsense checkpoint using bounded inspection, context.md handoff, contribution-ledger updates and human-owned verification.
---

# ResQsense checkpoint

Execute only the checkpoint named in the current human prompt. This skill
grants no additional permissions. The native plan is a guardrail, not
authorization.

## Resume route

1. AGENTS.md
2. context.md
3. Matching implementation-plan entry
4. Latest relevant contribution-ledger entry
5. Only necessary implementation files

Confirm on-disk state. Do not restart completed checkpoints.

## Communication

No acknowledgements, preambles, routine narration, conversational
updates, or unsolicited explanations. Execute directly. Report only
genuine blockers and the final implementation delta.

## Human-owned verification

Do not run `flutter build`, `flutter run`, `flutter test`, `dart test`,
`flutter analyze`, `dart analyze`, Gradle, emulators, or device deploy
unless a future human prompt explicitly authorizes that command.

Write tests if useful. Format changed Dart files. Do not execute tests
or analysis. Record unexecuted checks as PENDING. Never invent evidence.

Provide exact human verification commands at checkpoint end.

## Procedure

1. Identify the authorized checkpoint.
2. Recover state from prompt, plan, ledger, context.md, and disk.
3. Update context.md before editing.
4. Follow the prompt's inspection route.
5. Reuse existing implementation. Preserve frontend, namespace, protocol.
6. Implement the smallest correct authorized result.
7. Keep context.md current.
8. Update implementation-plan statuses and append a ledger entry.
9. Git only if the prompt authorizes it, and only after human
   verification evidence when the prompt requires that sequence.
   Stage explicit paths. No force-push or history rewrite.
10. STOP. Do not start the next checkpoint.

## Backend lock

The permanent backend lock applies to all frontend checkpoints. Read
public backend contracts and adapt only the frontend. Protect backend
source, public contracts, security, storage, dependencies, configuration,
existing backend tests, and the Wi-Fi diagnostic. Preserve pre-existing
edits, document backend limitations and defects, and confirm the lock via
a targeted read-only Git diff. Backend edits require a separate,
explicitly authorized backend optimization or defect-remediation checkpoint.

## Failure handling

- Unknown cause: bounded diagnostic before editing.
- Missing hardware: physical verification remains PENDING.
- Protocol conflict: report; do not silently redefine the wire contract.
- Origin URL mismatch: STOP and report.
- Ambiguous destructive action: do not execute.
