---
name: netcare
description: "Network caretaker shortcuts for Eden (toolbox management, discovery checks, diagnostics)."
metadata: {"clawdbot":{"requires":{"bins":["bash"]}}}
---

# Eden Network Caretaker Skill

Use this skill whenever you want a reliable, script-backed assistant for Eden's LAN maintenance work.

## Available helpers

- `{toolboxScript}` → Run `skills/netcare/scripts/check-toolbox.sh` to audit the toolbox, list installed utilities, and highlight missing packages that make me stuck.
- `network-mission` → Read `network-mission.md` to recall the unifying mission and reference the guardrails before touching non-network files.

## How to use

When you need a network tool or diagnostic, activate this skill and describe the task (e.g., "run the toolbox audit" or "build the share sync script"). I’ll execute the corresponding script, log the output, and either fix what’s missing or ask for permission before touching sensitive paths.
