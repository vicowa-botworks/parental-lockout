# Issue #246 — live reproduction of the stop-deadline hold

Run on `rodney-9950x`, systemd 259.9-0ubuntu0.1, user manager for uid 1000, 11 Nov 2026.

Authority boundary this run respects: `systemctl` (every spelling) is denied to an unattended unit by
`.opencode/opencode.jsonc`, so nothing here asks the manager for anything. The three doors used are
the three the issue itself names plus the filesystem:

  * `systemd-run --user` — creates throwaway transient units (`-G/--collect`, unique `plock246-*`
    names). The factory's own units are never named.
  * `journalctl --user` — systemd's own account of the stop, microsecond stamps.
  * `/sys/fs/cgroup/...` — whether the unit's cgroup still has tasks, which is the quantity the
    hold is waiting on.

Teardown is by killing probe processes this shell started (`kill -9`), never by asking the manager
to stop anything: an empty cgroup lets the unit finish going inactive on its own.

Arms:

| arm | unit | TimeoutStopSec | leaked descendant | paired timer |
| --- | --- | --- | --- | --- |
| control | `plock246-clean` | shipped 60 | no | no |
| A | `plock246-s60` | 60 (the value #254 shipped) | yes | no |
| B | `plock246-s600` | 600 (the 5460 arm, scaled) | yes | no |
| C | `plock246-timer` | 45 | yes, first entry only | `OnUnitInactiveSec=15s` |
