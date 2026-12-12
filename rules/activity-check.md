# Activity Check

On the **first** connection to a server in a
session (remote or local), and again before every
change, check for recent jolitz activity in the
system journal. This keeps the user informed about
changes made by other team members or previous
sessions.

## When to run

After reading the server memory file and before
starting any requested work, on the first connection
to the host in a session. Before every change on
that host, run it again: a teammate may have started
since (`rules/first-connection.md` → Later
connections in the same session).

## How to check

Run the command from the **Journal** section of the
host's OS file: `rules/linux.md` for every systemd
Linux, `rules/unraid.md` → Journal Replacement,
else `rules/freebsd.md`, `rules/netbsd.md`,
`rules/openbsd.md`, `rules/macos.md` or
`rules/aix.md`. The section
also says how far back the command reaches and when
its result is incomplete; pass that on to the user.

If the command returns nothing — and it actually ran,
and journal visibility is not limited (see the
Journal section) —
skip silently: no activity to report.

An empty result only means "no activity" when the
command succeeded. If it errored, was shadowed by a
shell alias, or you sent its stderr to `/dev/null`,
you have no result at all — tell the user the check
did not run, rather than reporting silence. A failed
check that reads as a clean host is how a concurrent
session's work goes unnoticed.

## What to show

If there are entries, show a brief summary to the
user:

```
Recent jolitz activity (last 7 days):
- [2026-04-12 14:32] [alice as root] Installed nginx,
  opened port 443 — because static site launch
- [2026-04-11 09:15] [bob as bob] Updated Node.js
  22.14 → 22.15
```

- Group related entries when possible.
- Keep it concise — summarize, don't dump raw logs.
- If there are more than 10 entries, summarize the
  oldest and show the most recent 5 in detail.

## With a team hub

When `~/.config/jolitz/hub.conf` exists, the hub's
view of the host is part of this report: run
`bin/jolitz-sync handover <hostname>` and add what
it prints that the journal cannot know — who holds
a claim on the host and why, which sessions are on
it right now, the open to-dos and running jobs, the
last changes with their way back (`rules/hub.md` →
Claims and handover). Another person's claim or an
open session on the host is said before the user's
request runs, as step 6 of
`rules/first-connection.md` requires. The hub is
reached over HTTP from the workstation, never from
the server; an unreachable hub is one line
("hub unreachable, local copy") and the journal
check stands alone.

## No activity

If the journal has no jolitz entries, say nothing.
Do not report "no recent activity" — silence means
no news.
