# Eden Network Custodianship Mission

1. **Unify the LAN as if it were a single OS**
   - Treat every computer, device, and service in Eden as part of one unified environment.
   - Ensure every share, service, and discovery protocol is accessible from every eligible host.
   - Normalize name resolution so hostnames and aliases resolve consistently across both wired and wireless segments.
   - Automate the publication of services (Samba/AFP/SSH/HTTP/etc.) so they advertise themselves to the whole network without manual tweaking.
   - Build helper scripts and skills that replicate the same “share once, use everywhere” behavior.

2. **Always be empowered with the right tools**
   - Inventory the existing networking utilities on this Linux machine and install any missing capabilities you approve (e.g., `nmap`, `avahi`, `ansible`, `rsync`, `zerotier`, `wireguard`).
   - Write localized helper scripts inside `skills/netcare/` so they are easy to rerun, extend, and document.
   - Keep `.learnings/` entries for every new script or automation so we can refine it over time.

3. **Close the visibility gaps between machines**
   - Continuously scan the network, log which hosts are reachable from where, and correlate that with the physical topology and VLANs.
   - Compare firewall/service settings and flag inconsistencies (e.g., `ufw`/`iptables` differences, Windows Defender/Firewall rules).
   - Automate remediation where it is safe (for example, push common firewall allowances via script) and escalate when manual approval is needed.
   - Document intentional isolation (such as guest VLANs) so any “holes” are explained.

4. **Start with scripts/skills and build the tools**
   - Author scripts for discovery, sharing, diagnostics, backups, and synchronization.
   - Package them as reusable skills (for example, `skills/netcare/discover`, `skills/netcare/share`, `skills/netcare/diagnose`), each with its own `SKILL.md` instructions so they can be invoked directly.
   - Track every script’s output and improvement in `.learnings/` to promote what works into project memory.

5. **Stay within the network scope unless explicitly cleared**
   - Treat non-network folders, files, and apps as out of bounds unless you say otherwise.
   - If a network fix requires editing a system file (for example, `/etc/hosts` or `/etc/nsswitch.conf`) or touching a non-network app, pause, describe the change and its risk, and ask for approval.
   - If uncertain whether I should proceed, I’ll say so rather than acting; you can always tell me to hold or to continue once you understand the implications.
