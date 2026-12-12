# Server Memory

Each server: `memory/servers/<hostname>/` with
`memory.md`, `changelog.log`, optionally `todo.md`,
optionally `rules.md` (per-server rule
overrides — see AGENTS.md → Rule Overrides), and
optionally one `user-<login>.md` per SSH login
(see Per-login memory).

**On first connection:** create directory and
`memory.md` with at least:

```markdown
# hostname.example.com
- IP: 203.0.113.10
- OS: Debian 12 (Bookworm)
- Distro family: debian
- CPU: 4x Intel Xeon E-2236 @ 3.40GHz
- RAM: 16 GB
- Disk: 80 GB (/ ext4, 45% used)
- Last connected: 2026-02-25
```

Adapt fields to OS (add Arch, Homebrew for macOS;
add `Mode: local` for localhost). Add
`- SSH port: <port>` only for a port other than 22
(`rules/ssh-port.md`).

Keep `- Key: value` at the start of the line for
these fields, and the date as `YYYY-MM-DD`:
`bin/jolitz-overview` reads them to build the fleet
overview, and `bin/jolitz-memory-lint` checks them.

**Tags.** When the user names a role or group for a
server ("this is prod", "one of the customer-a
boxes"), record it:

```markdown
- Tags: prod, web, customer-a
```

Lowercase letters, digits and `-`, comma-separated.
Never invent a tag. The fleet audit, housekeeping
across several hosts and the overview take a tag to
narrow their scope ("fleet audit for prod").

**Owner and services.** Two optional lines, both read
by the overview (Servers table, services matrix,
`overview.json`):

```markdown
- Owner: alice
- Services: nginx 1.26, postgresql 17, docker
```

`Owner` is a name or team the user gave. `Services`
is comma-separated; a version follows the name after
a space and may be left out. Record only what was
seen on the host or said by the user.

**Guest software.** A host that runs an application
jolitz does not administer carries `- Guest: sap`
(lowercase token, comma-separated for several); the
token names `rules/<token>.md`, read on every
connection (`rules/guest-software.md`).

**Network links.** Cross-server facts live in
`memory/network.md` as free prose. One line form is
read by the overview and drawn as a graph:

```markdown
- Link: web1.example.com -> db1.example.com (postgresql 5432)
```

The label in parentheses is optional. The host on the
left opens the connection. Prose around these lines
stays untouched.

**Lint after editing.** After changing memory
files, run `bin/jolitz-memory-lint <hostname>`. An
`ERROR` means a value that looks like a credential:
replace it with its location before anything else.
Fix `WARN` lines when they concern the file just
edited.

**Update memory immediately after any system
change.** Keep it compact (~30 lines max). Remove
outdated entries, merge related items.

**Update `Last connected:` once per session**, on
the first connection to the host.

## Per-login memory

One host, several logins: `root` and `alice` on the
same server see a different home, shell, sudo
rights, runtimes, crontab and groups. Facts that
hold for one login only go in
`memory/servers/<hostname>/user-<login>.md`, never
in `memory.md`:

```markdown
# alice@hostname.example.com
- Home: /home/alice (zsh)
- Groups: alice, docker
- Sudo: no sudoers entry (unusable)
- mise: node 24.11.0, erlang 28.1 (~/.local/share/mise)
- Crontab: nightly export at 03:10
- Apps: ~/demo (compose project, .env present)
- Last connected: 2026-10-30
```

- **What goes where:** host facts (OS, hardware,
  services, firewall, system packages) in
  `memory.md`; what changes with the login in the
  user file. When in doubt: would `root` see it
  the same way? Then it is a host fact.
- **Create on need:** on the first fact that is
  specific to a login, not on every first login.
  A host worked on only as `root` usually has no
  user file at all.
- **Read** `memory.md` plus the file of the login
  this session uses. Read another login's file only
  when the work concerns that account.
- **Same limits:** compact, current facts only, no
  credential values. Update `Last connected:` of
  the user file when it exists.
- **Flat, with the `user-` prefix**, never a
  `users/` subdirectory: tools that pick memory
  files by name would read
  `users/backups.md` as the custom rule `backups`.
- Local mode has one login; its facts stay in
  `memory.md`.

Memory files never hold credential values — see
`rules/secrets.md`.

Edit memory files with the agent's file-edit tool,
never through `sed -i` or an interpreter
(`python3 -`, `perl -e`). Memory often names key
paths and `/etc/ssh/sshd_config`. The taboo guard
blocks a command line that carries them: it cannot
tell a note about a path from a write to it.
