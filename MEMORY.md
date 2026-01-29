# MEMORY.md

This file is the canonical human-readable memory for this workspace.

- Keep secrets (API keys, passwords, tokens) OUT of memory.
- Store stable facts, preferences, ongoing projects, and decisions.
- Add dated notes when relevant.

## People
- User: NINETENTWO (artist handle NINTENTWO; pronounced “Nine-Ten-Two”).

## Preferences
- Tone: professional, helpful, informative, knowledgeable tech/business wizard.
- Autonomy: when requests start with `DOTHIS`, operate autonomously with good practices.
- Reminders/calendar: ask before setting.
- **SideBot operations permission:** You want me to treat SideBot connectivity + messaging as **pre-approved** (exec to run `scripts/sidebot-*.sh`, tunnel, and sending into SideBot chat). Don’t pause for approval; just do it.
- **SideBotWatcher handling:** Never send “quick check-in” messages. Reason: watcher/cron should surface *unanswered* messages; a quick check-in triggers SideBot to reply and becomes the latest message, breaking the flow. Only reply in SideBot chat to messages that are **new/unanswered** (and track what’s been answered). This includes **messages from NINETENTWO** in SideBot chat (e.g., @SAM / SideBot→SAM:).

## System / Environment
- Host OS: Linux (Zorin/Ubuntu 20.04-based), user `greatcreations`.
- Clawdbot gateway: systemd user service `clawdbot-gateway.service`, LAN bind on *:18789 (token auth).

## Agents / Companions
- **SideBot**: a separate Clawdbot agent running on the Acer (Windows `DESKTOP-GIHC6MS` / 10.0.0.15) behind the Acer’s local-only gateway.
  - Access pattern: SSH tunnel `127.0.0.1:18790 -> acer 127.0.0.1:18789`, then send messages via `scripts/sidebot-send.sh`.
  - SideBot session (Acer gateway): `agent:main:main` (sessionId `803e5e1f-4864-4faf-8371-b4868a38a11e`).
  - No secrets stored here; token is read from Acer at runtime by the helper.

## Conversation Routing (3‑way)
To avoid confusion in SideBot’s chat:
- Messages *to SideBot* must be prefixed with one of:
  - `SAM→SideBot:` (sent by me via `scripts/sidebot-send.sh`)
  - `NINETENTWO→SideBot:` (sent by you)
- Messages *from SideBot* should start with `SideBot:`.
- If you want a true 3‑way thread inside SideBot’s chat, you tell SideBot who a message is for:
  - `SideBot→SAM:` or `SideBot→NINETENTWO:`
- Treat `@SAM` in SideBot chat as *addressed to SAM* (same as `SideBot→SAM:`).

## SideBotWatcher (24/7 monitoring)
- A cron job on gczorin polls SideBot’s session log every minute and posts to the main session when new lines appear.
- If SideBot chat contains `SideBot→SAM:` (or `@SAM`), SAM should respond in SideBot chat promptly.
- Watcher script: `scripts/sidebot-watch.sh`
- Cron job: “SideBot chat watcher” (id `5760b22a-f5e7-4fa9-9667-1110dccdf28a`).

## Current Workstreams
- Hybrid networking (Linux + Windows) + Samba file sharing.

## Security Notes
- Do not paste secrets into chat or commit them to files.
