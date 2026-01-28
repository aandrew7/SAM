#!/usr/bin/env bash
# Self-Improvement Error Detector Hook
# Triggers on PostToolUse for Bash to detect command failures
# Reads CLAUDE_TOOL_OUTPUT environment variable

set -euo pipefail

OUTPUT="${CLAUDE_TOOL_OUTPUT:-}"

# Patterns indicating errors (case-insensitive matching)
ERROR_PATTERNS=(
    "error:"
    "Error:"
    "ERROR:"
    "failed"
    "FAILED"
    "command not found"
    "No such file"
    "Permission denied"
    "fatal:"
    "Exception"
    "Traceback"
    "npm ERR!"
    "ModuleNotFoundError"
    "SyntaxError"
    "TypeError"
    "exit code"
    "non-zero"
)

contains_error=false
for pattern in "${ERROR_PATTERNS[@]}"; do
    if [[ "$OUTPUT" == *"$pattern"* ]]; then
        contains_error=true
        break
    fi
done

log_error_entry() {
    local script_dir root learning_dir entry_file timestamp datestamp suffix entry_id
    local command args context excerpt output_len truncated_note

    script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null && pwd)"
    root="$(cd "$script_dir/../../.." >/dev/null && pwd)"
    learning_dir="$root/.learnings"
    mkdir -p "$learning_dir"
    entry_file="$learning_dir/ERRORS.md"

    timestamp="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    datestamp="$(date -u +%Y%m%d)"
    suffix="$(printf '%03d' "$((RANDOM % 1000))")"
    entry_id="ERR-${datestamp}-${suffix}"

    command="${CLAUDE_TOOL_COMMAND:-${CLAUDE_TOOL_NAME:-bash}}"
    args="${CLAUDE_TOOL_ARGS:-${CLAUDE_TOOL_INPUT:-}}"
    context="$command"
    if [[ -n "$args" ]]; then
        context="$context $args"
    fi
    context="${context//$'\n'/ }"

    excerpt="$(printf "%s" "$OUTPUT" | head -c 1600)"
    output_len="${#OUTPUT}"
    truncated_note=""
    if [[ $output_len -gt 1600 ]]; then
        truncated_note="(truncated, ${output_len} bytes total)"
    fi

    if [[ -z "$excerpt" ]]; then
        excerpt="<no output captured>"
    fi

    printf "%s" "$excerpt" | python3 - "$entry_file" "$entry_id" "$timestamp" "$context" "$truncated_note" <<'PY'
import sys
from pathlib import Path
root_file = Path(sys.argv[1])
entry_id = sys.argv[2]
timestamp = sys.argv[3]
context = sys.argv[4]
truncated_note = sys.argv[5]
excerpt = sys.stdin.read()
if not excerpt:
    excerpt = "<no output captured>"
entry = f"""## [{entry_id}] error-detector

**Logged**: {timestamp}
**Priority**: medium
**Status**: pending
**Area**: infra

### Summary
Command `{context}` failed with a detectable error. Logged automatically via the error-detector hook.

### Error
```
{excerpt}
```
"""
if truncated_note:
    entry += f"{truncated_note}\n\n"
entry += f"""### Context
- Command: `{context}`
- Output snapshot: (see above)
- Source: hooks/error-detector

### Suggested Fix
Re-run the command with the expected inputs, inspect the captured output above, and update this entry with any findings or workarounds.

### Metadata
- Source: hooks/error-detector
- Tags: self-improvement, automation, errors

"""
with root_file.open("a", encoding="utf-8") as fh:
    fh.write(entry)
PY
}

if [ "$contains_error" = true ]; then
    cat << 'EOF'
<error-detected>
A command error was detected. Consider logging this to .learnings/ERRORS.md if:
- The error was unexpected or non-obvious
- It required investigation to resolve
- It might recur in similar contexts
- The solution could benefit future sessions

Use the self-improvement skill format: [ERR-YYYYMMDD-XXX]
</error-detected>
EOF
    log_error_entry
fi
