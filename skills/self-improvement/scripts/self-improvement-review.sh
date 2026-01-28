#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/../../.." >/dev/null && pwd)"
python3 - "$root" <<'PY'
import sys
import pathlib
import re
import datetime

root = pathlib.Path(sys.argv[1])
learning_dir = root / ".learnings"
if not learning_dir.exists():
    print(".learnings directory not found yet. Nothing to review.")
    sys.exit(0)
entries = []
pattern = re.compile(r"(## \[[^\]]+\].*?)(?=^## \[|\Z)", re.S | re.M)
for path in sorted(learning_dir.glob("*.md")):
    text = path.read_text(encoding="utf-8")
    for match in pattern.finditer(text):
        block = match.group(1).strip()
        if not block:
            continue
        header = block.splitlines()[0]
        if not header.startswith("## ["):
            continue
        entry_id = header.split("]")[0].lstrip("## [")
        status_match = re.search(r"\*\*Status\*\*:\s*([^\n]+)", block, re.IGNORECASE)
        priority_match = re.search(r"\*\*Priority\*\*:\s*([^\n]+)", block, re.IGNORECASE)
        summary_match = re.search(r"### Summary\s+(.*?)(?:\n###|\Z)", block, re.S)
        summary = summary_match.group(1).strip().replace("\n", " ") if summary_match else "(summary not found)"
        entries.append({
            "file": path.name,
            "id": entry_id,
            "status": (status_match.group(1).strip().lower() if status_match else "unknown"),
            "priority": (priority_match.group(1).strip().lower() if priority_match else "unknown"),
            "summary": summary
        })
if not entries:
    print("No .learnings entries found. Nothing to review.")
    sys.exit(0)
now = datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')
status_counts = {}
file_counts = {}
for entry in entries:
    status_counts[entry["status"]] = status_counts.get(entry["status"], 0) + 1
    file_counts[entry["file"]] = file_counts.get(entry["file"], 0) + 1
pending = [entry for entry in entries if entry["status"] == "pending"]
pending_by_priority = {}
for entry in pending:
    pending_by_priority[entry["priority"]] = pending_by_priority.get(entry["priority"], 0) + 1
priority_order = {"critical": 0, "high": 1, "medium": 2, "low": 3}
print(f"Self-improvement review summary ({now})")
print(f"- Tracked entries: {len(entries)} across {len(file_counts)} file(s): {', '.join(sorted(file_counts.keys()))}")
if status_counts:
    status_line = ', '.join(f"{status}: {count}" for status, count in sorted(status_counts.items()))
    print(f"- Status breakdown: {status_line}")
if pending:
    pending_line = ', '.join(f"{priority}: {pending_by_priority[priority]}" for priority
                            in sorted(pending_by_priority.keys(), key=lambda p: priority_order.get(p, 99)))
    print(f"- Pending entries by priority: {pending_line}")
else:
    print("- No pending entries at the moment.")
if pending:
    print("\n### Pending entries")
    pending_sorted = sorted(pending, key=lambda entry: (priority_order.get(entry["priority"], 99), entry["id"]))
    for entry in pending_sorted:
        summary = entry["summary"].strip()
        print(f"- {entry['id']} ({entry['priority']}) [{entry['file']}] – {summary}")
PY
