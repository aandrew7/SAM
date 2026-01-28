# ERRORS

## [ERR-20260128-741] error-detector

**Logged**: 2026-01-28T09:48:08Z
**Priority**: medium
**Status**: pending
**Area**: infra

### Summary
Command `ls /does/not/exist` failed with a detectable error. Logged automatically via the error-detector hook.

### Error
```
<no output captured>
```

### Context
- Command: `ls /does/not/exist`
- Output snapshot: (see above)
- Source: hooks/error-detector

### Suggested Fix
Re-run the command with the expected inputs, inspect the captured output above, and update this entry with any findings or workarounds.

### Metadata
- Source: hooks/error-detector
- Tags: self-improvement, automation, errors

---

## [ERR-20260128-002] github-cli-auth-subcommand-missing

**Logged**: 2026-01-28T10:19:30-08:00
**Priority**: medium
**Status**: pending
**Area**: infra

### Summary
`gh auth login` failed because the `gh` command on this machine is not GitHub CLI (it appears to be a different tool, likely “gitsome”), so it has no `auth` subcommand.

### Error
```
Error: No such command "auth".
```

### Context
- User ran: `gh auth login`
- Current `gh --help` output shows “Configure gitsome”, which is not the official GitHub CLI.

### Suggested Fix
- Install official GitHub CLI (`gh`) and ensure it comes first in PATH.
- Then authenticate and push again.

### Metadata
- Reproducible: yes
- Related Files: none

---
## [ERR-20260128-003] install-github-cli-apt

**Logged**: 2026-01-28T10:30:00-08:00
**Priority**: medium
**Status**: pending
**Area**: infra

### Summary
Attempted `apt-get install gh` after removing gitsome, but Ubuntu/Zorin focal repos do not provide package `gh` by default.

### Error
```
E: Unable to locate package gh
```

### Context
- OS appears Ubuntu 20.04 (focal) / Zorin.
- Need to add GitHub CLI apt repo or install via alternative method.

### Suggested Fix
Add GitHub CLI apt repository (packages.github.com) then install `gh`.

### Metadata
- Reproducible: yes

---
## [ERR-20260128-001] ssh-powershell-quoting

**Logged**: 2026-01-28T21:55:00Z
**Priority**: medium
**Status**: pending
**Area**: infra

### Summary
Bash command failed due to mismatched quoting when running PowerShell via ssh from bash -lc.

### Error
```
/bin/bash: -c: line 0: syntax error near unexpected token `)'
/bin/bash: -c: line 0: `bash -lc 'ssh -o BatchMode=yes -o ConnectTimeout=8 aandr@10.0.0.15 "powershell -NoProfile -Command \"(Get-ComputerInfo).WindowsProductName; (Get-ItemProperty -Path \'HKLM:\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\').EditionID\""''
```

### Context
- Needed Windows edition check before enabling RDP.
- Multiple nested quoting layers (bash -lc inside bash -lc + ssh + PowerShell) caused the shell to mis-parse parentheses and quotes.

### Suggested Fix
Use simpler quoting (avoid nesting bash -lc) or use PowerShell `-EncodedCommand`.

### Metadata
- Reproducible: yes
- Tags: ssh, powershell, quoting

---
