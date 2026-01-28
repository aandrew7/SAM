# Eden Network Toolbox Checklist

## Purpose
This checklist keeps the toolbox I need to be Eden's network caretaker lean, complete, and ready for any task. The scripts in `skills/netcare/scripts/` use this inventory to audit what’s available and to remind me which packages to install before taking action.

## Essential utilities (baseline)
Every Linux caretaker should have these installed. When any are missing, I log it, ask for permission, and install them before running dependent automations.

| Package | Purpose |
|---|---|
| `nmap`, `arp-scan` | Network discovery and host/service scanning. |
| `iproute2`, `iputils-ping`, `traceroute` | Routing, address, and latency diagnostics. |
| `tcpdump`, `tshark` | Packet capture and live analysis. |
| `netcat`, `sshpass`, `curl` | Raw sockets, scripted SSH/shell automation, HTTP tooling. |
| `dnsutils` (`dig`, `nslookup`) | DNS troubleshooting, verifying name resolution. |
| `avahi-utils` | mDNS/zeroconf service discovery across the LAN. |
| `smbclient`, `rsync` | SMB/NFS share exploration and sync tooling. |
| `python3`, `jq` | Automation helpers and JSON parsing. |
| `git` | Version control for scripts and notes, to capture every learning. |

*(If Eden’s tooling needs additional utilities like `zerotier-cli`, `wireguard-tools`, or vendor CLIs, they get added to this doc.)*

## Installation plan
1. Run `skills/netcare/scripts/check-toolbox.sh` to see which packages are missing. The script emits a list and a suggested `sudo apt install ...` command.
2. For each missing tool, review the risk/impact, confirm the package manager (Ubuntu apt, Debian apt, etc.), then install it with your approval:
    ```bash
    sudo apt update
    sudo apt install nmap arp-scan traceroute tcpdump tshark netcat dnsutils avahi-utils smbclient rsync sshpass curl jq
    ```
3. If a tool isn’t available via default repos (e.g., vendor-specific CLI), download its release artifact or add the vendor repository as needed. Document every new tool in this checklist and in `.learnings/netcare-toolbox.md`.

## Toolbox readiness checklist
- [x] Confirm Linux host has root privileges and internet access for package installs.
- [x] Audit current toolbox using `skills/netcare/scripts/check-toolbox.sh`. Log the output to `.learnings/` for reference.
- [ ] Install any missing packages (see script output). Ask before modifying system-level configs.
- [ ] Keep a running note of `sudo apt` commands and the timestamps when packages were added.
- [ ] Extend the script to record versions/resolution for future automation (e.g., verifying Link Layer across updated tooling).

## Next steps
- Create a `skills/netcare/scripts/install-toolbox.sh` helper that runs `sudo apt install` for the approved list; ensure it is safe (confirm user approval) before automating installations.
- Build skills like `netcare audit`, `netcare share`, and `netcare diagnose` that call the helper scripts and capture the output for logs or `.learnings/` entries.
- Link this checklist to the Eden mission (`network-mission.md`) and remind myself of guardrails before modifying non-network assets.
