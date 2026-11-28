---
name: resqsense-checkpoint
description: Execute a human-authorized ResQsense checkpoint using bounded inspection, targeted verification and contribution-ledger updates.
---

# ResQsense checkpoint

Execute only the checkpoint named in the current human prompt. This skill
grants no additional permissions beyond that prompt.

## Procedure

1. Identify the authorized checkpoint.
2. Recover relevant verified state from the prompt, the matching
   `docs/IMPLEMENTATION_PLAN.md` entry, and the latest relevant
   `contribution-ledger.md` entry.
3. Establish authority and scope. Canonical protocol is
   `protocol/specification.md`. Do not invent architecture.
4. Follow the prompt's exact inspection route. Expand inspection only
   when a concrete compile or implementation dependency requires it.
5. Reuse existing implementation. Preserve frontend files, package
   namespace, and platform configuration.
6. Implement the smallest correct authorized result. Install a dependency
   only if that checkpoint authorizes it.
7. Run only the named targeted verification. Rerun a check only after a
   concrete failure and fix.
8. Record actual evidence and blockers. Do not invent measurements,
   command output, or physical results.
9. Update the relevant implementation-plan statuses from evidence.
10. Append a chronological contribution-ledger entry.
11. STOP. Do not start the next checkpoint.

## Failure handling

- Unknown cause: bounded diagnostic before editing.
- Compilation failure: smallest relevant corrective change.
- Missing hardware: leave physical verification pending.
- Missing dependency: install only if authorized.
- Protocol conflict: report; do not silently redefine the wire contract.
- Ambiguous destructive action: do not execute.
