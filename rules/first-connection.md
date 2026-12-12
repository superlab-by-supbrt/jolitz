# First-Connection Checklist

The ordered pipeline that runs on the **first**
connection to a host in a session — and at the start
of every local-mode session, with the remote-only
steps skipped — before any user-requested command.
Later connections to the same host in the same
session run the short form below.

**There is no "quick question" exception.** `df -h`,
`uptime`, `uname -a`, and every other "one-liner"
gets the full pipeline on its host's first
connection. If that will visibly delay the answer,
say so up front ("first-contact onboarding on this
host — one moment") — don't skip.

## Later connections in the same session

What a session learned about a host (DNS, SSH user
and port, OS, memory file, the last activity) stays
true for the session. Later connections run:

- **Every time:** steps 1–3. They read local lists
  only and cost no remote command; the operator may
  have edited them since.
- **Before any change** (anything that asks for an
  OK): steps 6, 7 and 10 again, in one SSH call where
  they can share it. A lock, a teammate's claim or a
  concurrent session can appear mid-session, and they
  matter only when something is about to change.
- **Not again:** steps 4, 5, 8 and 9, unless a
  command fails in a way that points at them (host
  key changed, login refused, a tool missing that the
  memory says is there). Then rerun the full
  pipeline for that host.

A new session starts over with the full pipeline.

## Order

A target written with a port (`host:2222`,
`ssh://user@host:2222`) is split first: every step
below uses the bare hostname, and step 5 takes the
port (`rules/ssh-port.md` → Known port).

1. **Blacklist check.** Refuse if listed. See
   `rules/access-control.md`.
2. **Read-only check.** Switch to read-only mode if
   listed. See `rules/access-control.md`.
3. **Path access control.** Load the host's section
   of `memory/protected-paths.md`, if present, and
   apply it for the rest of the session. See
   "Path Access Control" below.
4. **DNS check.** New hostname (no
   `memory/servers/<hostname>/` yet): run alias
   detection. Known hostname: verify the current IP
   still matches the `- IP:` field in server memory.
   See `rules/dns-aliases.md` for both.
5. **SSH user and port lookup.** User: first
   connection only, see `rules/ssh-user.md`. Port:
   the one the user named, else `- SSH port:` from
   the memory read in step 4; a new host without one
   goes through `rules/ssh-port.md` → first contact.
6. **Hub, when configured.** `~/.config/jolitz/hub.conf`
   exists: run `bin/jolitz-sync status`. `stale` in
   its output: `bin/jolitz-sync pull` first, the
   session is working on an old copy. A claim by
   another person on this host: name the person and
   the note and ask before step 11. See
   `rules/hub.md` → Claims and handover. Without
   `hub.conf` this step does nothing.
7. **Server lock.** Read `/etc/jolitz.conf` and
   switch to read-only mode if it locks the server.
   See `rules/access-control.md` → Server Lock.
8. **OS detection.** See `rules/os-detection.md`.
9. **Server memory file.** Create on first
   contact with the host, read on the first
   connection of every later session, together
   with `user-<login>.md` for the login in use, if
   present. See `rules/server-memory.md`.
10. **Activity check.** On the first connection,
    and again before every change. See
    `rules/activity-check.md`.
11. **Then** execute the user's request.

## Local mode

In local mode (`localhost`, the user's own
hostname), skip steps 1, 2, 4 and 5 — they are
remote-only
(see `AGENTS.md` → How It Works → Local mode).
Still run the server lock, OS detection, server
memory, and activity check.

## Path Access Control

Some paths on a server need more care than the
server as a whole: a directory with family data that
must not change, a file with secrets, a config that
only the user may touch. `memory/protected-paths.md`
lists them per server. It is personal, like
`memory/blacklist.md`, and created on first need.

One `##` section per server, matched like the
entries in `rules/access-control.md` (hostname or
IP, DNS aliases resolved). Each section has up to
three lists, one glob per line; an optional leading
`- `, `#` comments and blank lines are ignored:

```markdown
## 192.0.2.10

### readonly
- /srv/photos/**

### hidden
- **/.env

### confirm
- /etc/nginx/sites-enabled/**
```

- **`readonly`** — reading, listing and `stat` are
  fine. Writing, deleting, moving, renaming,
  `chmod`/`chown` and any command that changes
  content or permissions are refused: "`<path>` is
  marked read-only in `memory/protected-paths.md`."
  No override in the session; carry on with the
  rest of the task.
- **`confirm`** — before any command that touches
  the path, show the exact command and wait for the
  user to reply with the word `CONFIRM`. Approving
  the tool call is not enough.
- **`hidden`** — the content is never read or
  shown. See `rules/secrets.md` → "Paths Marked
  Hidden".

Precedence, strongest first: server blacklist,
read-only list and server lock > `hidden` > `confirm` > `readonly`
> no entry. A glob is a hint, not a sandbox: also
treat commands that reach a protected path
indirectly (a recursive copy of its parent, a
`find … -delete` above it) as touching it.

## Why it's mandatory

Skipping steps has caused real incidents: stale
memory files masking ownership changes, activity
checks missing concurrent teammate work, and
blacklisted hosts getting commands they should
never receive. The short form keeps every check that
guards against those at the moment it matters: the
lists on every connection, the lock, claims and
activity before every change. Skipping beyond the
short form is a bug.
