# RUNBOOK — SAM ↔ SideBot Operations & Handoffs

## What this is
This file is the shared **operational runbook + task handoff board** for the 3‑way workflow:
- **NINETENTWO** (human)
- **SAM** (this gczorin Clawdbot)
- **SideBot** (Acer Clawdbot)

## SideBot Rules (must-follow)
**Rule: Tasks, not commands.**
- When requesting help from SAM, SideBot must describe the *task/outcome needed* (what to verify, what evidence to collect, what state to reach).
- SideBot must **not** propose specific shell/PowerShell commands unless explicitly asked.
- If SideBot needs something run client-side, it should ask for the *result/artifacts* (exact log lines, error text, screenshots, etc.), not the command to produce them.

Use it to:
- track “who owns what” without re-explaining context
- run quick health checks (gateway/node/SSH/DNS)
- hand off tasks cleanly between gczorin (client-side) and Acer (server-side)

## Why it exists in 2 places
There are two copies on purpose:
- **gczorin copy (SAM)**: `/home/greatcreations/clawd/RUNBOOK.md`
- **Acer copy (SideBot)**: `C:\Users\aandr\clawd\RUNBOOK.md`

Reason: each agent can reliably read/edit its **local workspace** even if the other machine is offline. We keep the content aligned by copying changes when needed.

---

## Task Card Template
**OWNER**: SAM | SideBot | BOTH | NINETENTWO
**NEXT ACTION**:
**BLOCKER / NEEDS**:
**DONE CRITERIA**:
**NOTES / OUTPUTS**:

---

## Active Tasks
- (add task cards here)

---

## Health Check (Quick)
### gczorin (Linux)
- `clawdbot gateway status`
- `clawdbot nodes status`
- `ss -lntp | grep -E ':(22|18789)\b' || true`
- `getent hosts DESKTOP-GIHC6MS.local || true`

### Acer (Windows)
- `schtasks /Query /TN "Clawdbot Gateway" /V /FO LIST | findstr /I "Status Last Run Result"`
- `schtasks /Query /TN "Clawdbot Node" /V /FO LIST | findstr /I "Status Last Run Result"`
- `netstat -ano | findstr :22`
- `Get-Service sshd,SshdBroker | ft Status,Name,StartType`

---

## SSH Key Auth Notes (Windows Admin Group)
- If user is in **Administrators**, Windows OpenSSH may use:
  - `C:\ProgramData\ssh\administrators_authorized_keys`
  via `Match Group administrators`.

---

## Name Resolution / mDNS
- Prefer `.local` names via mDNS/Avahi.
- If `.local` is flaky, fall back to static IPs in scripts.
