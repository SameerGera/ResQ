---
name: resqsense-checkpoint
description: Execute a human-authorized ResQsense checkpoint using bounded inspection, targeted verification, context.md handoff and contribution-ledger updates.
---

# ResQsense checkpoint

Execute only the checkpoint named in the current human prompt. This skill
grants no additional permissions beyond that prompt. The native plan is
a guardrail, not authorization.

## Resume route

1. AGENTS.md
2. context.md
3. Matching implementation-plan entry
4. Latest relevant contribution-ledger entry
5. Only necessary implementation files

Confirm on-disk state. Do not restart completed checkpoints. Do not
repeat verification without a concrete reason.

## Procedure

1. Identify the authorized checkpoint.
2. Recover verified state from prompt, plan entry, ledger, and context.md.
3. Update context.md before editing.
4. Follow the prompt's inspection route.
5. Reuse existing implementation. Preserve frontend, namespace, protocol.
6. Implement the smallest correct authorized result.
7. Keep context.md current at milestones, failures, and verification.
8. Run only named targeted verification.
9. Update implementation-plan statuses and append a ledger entry.
10. If the prompt authorizes Git: inspect origin/branch, stage only
    checkpoint paths, review the staged diff, commit after checks, push.
    No force-push, reset, history rewrite, or remote replacement.
11. STOP. Do not start the next checkpoint.

## Failure handling

- Unknown cause: bounded diagnostic before editing.
- Compilation failure: smallest relevant corrective change.
- Missing hardware: leave physical verification pending.
- Missing dependency: install only if authorized.
- Protocol conflict: report; do not silently redefine the wire contract.
- Origin URL mismatch or ambiguous Git conflict: STOP and report.
- Ambiguous destructive action: do not execute.
