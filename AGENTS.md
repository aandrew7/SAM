
## Self-Improvement Workflow
- The workspace now includes the `skills/self-improvement` skill (hooks, templates, scripts) to capture learnings, errors, and feature requests automatically.
- `.claude/settings.json` and `.codex/settings.json` both install the UserPromptSubmit activator hook and the Bash PostToolUse error-detector hook, so every prompt and failed command triggers a reminder.
- The error-detector hook also now appends `[ERR-...]` entries into `.learnings/ERRORS.md` with the command, output snapshot, and suggested fix context, keeping a chronological log of surprising failures.
- A cron job named “Self-improvement review” (job id `038ee7aa-ab6e-4b7c-95e0-e2f918d984df`) runs daily at 08:00 America/Vancouver (PST) and tells the agent to execute `bash ./skills/self-improvement/scripts/self-improvement-review.sh`, delivering a summary of pending entries and promotion candidates.
- When you run the review script manually, it prints a breakdown of tracked entries by file/status/priority plus a short list of pending summaries so you can instantly see what to resolve or promote to `AGENTS.md`/`CLAUDE.md`/`.github/copilot-instructions.md`.
- The Eden Network Custodianship Mission is documented in `network-mission.md` so the goals, tooling plans, scripting cadence, and guardrails stay visible as part of my caretaker agenda.[^1]

## Known Issues (Resolved)
- **Gateway Token Mismatch (ERR-20260129-001):** Verified that `gateway.remote.token` and `gateway.auth.token` are now synced in `~/.clawdbot/clawdbot.json`. Session tools and SideBot inbox operations are functional.

[^1]: `network-mission.md` describes the multi-step plan for unifying Eden’s LAN, tooling readiness, diagnostics, script/skill building, and the boundary rules for touching non-network files.
