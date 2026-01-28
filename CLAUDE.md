# CLAUDE.md

## Self-Improvement
- Keep the `skills/self-improvement` skill installed in this workspace to remind you after each prompt and failed Bash command. The activator hook lives at `.claude/settings.json`/`.codex/settings.json` and prints `<self-improvement-reminder>` while the error detector emits `<error-detected>` plus an entry in `.learnings/ERRORS.md` whenever faulty commands run.
- Auto-logged errors include the command, the captured output, and a suggested fix so you can revisit them in context without re-running the same step.
- A cron job (`Self-improvement review`, job id `038ee7aa-ab6e-4b7c-95e0-e2f918d984df`) runs every morning at 08:00 America/Vancouver and asks the agent to execute `bash ./skills/self-improvement/scripts/self-improvement-review.sh`, which summarizes pending learnings by priority and highlights candidates for promotion into project memory.
- When you spot broadly useful lessons, promote them to `AGENTS.md`, `CLAUDE.md`, or `.github/copilot-instructions.md` so future sessions pick up the rule without rereading `.learnings/`.
