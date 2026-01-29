# Errors

## [ERR-20260129-001] sessions_list unauthorized (gateway token mismatch)

**Logged**: 2026-01-29T04:50:00Z
**Priority**: high
**Status**: pending
**Area**: infra

### Summary
Clawdbot session tools fail with `gateway closed (1008): unauthorized: gateway token mismatch`, preventing SideBot inbox scan/reply.

### Error
```
gateway closed (1008): unauthorized: gateway token mismatch (set gateway.remote.token to match gateway.auth.token)
Gateway target: ws://127.0.0.1:18789
Source: local loopback
Config: /home/greatcreations/.clawdbot/clawdbot.json
Bind: lan
```

### Context
- Operation attempted: `sessions_list` (to read SideBot chat history)
- Environment: /home/greatcreations/clawd, host gczorin

### Suggested Fix
- Inspect `/home/greatcreations/.clawdbot/clawdbot.json` for `gateway.remote.token` vs `gateway.auth.token` and align them.
- Then restart the gateway (`clawdbot gateway restart`).

### Metadata
- Reproducible: yes
- Related Files: /home/greatcreations/.clawdbot/clawdbot.json

---
