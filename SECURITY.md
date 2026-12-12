# Security

jolitz runs commands on production servers, often as root. A
hole in the guard, in a rule or in the hub can cost a server.

## Reporting

Report a vulnerability in private, not as a public issue:
on GitHub under **Security → Report a vulnerability** in this
repository. Say what you ran, on which version (`cat VERSION`)
and what happened. For the guard, the command line that passed
is enough; do not run it on a host.

## What counts

- A command or file edit that reaches a taboo effect and
  passes the guard (`.claude/hooks/guard-taboos.sh`,
  `.opencode/plugins/jolitz-guard.js`). The effects are listed
  at the top of the hook and in `docs/safety.md`.
- A way for the agent to lift the guard or the server lock
  itself.
- Anything in the hub that reads or writes without the role it
  needs, keeps a token in clear text or runs a command.
- A rule that tells the agent to do something destructive
  without asking.

## What does not

The guard is a backstop against mistakes, not a sandbox
(`docs/safety.md`). A target built at run time, an archive
unpacked into place, or a command the operator runs after
setting `JOLITZ_GUARD_DISABLE=1` are outside what it claims.
`docs/safety.md` also names the forms left open on purpose.

## Versions

Only the latest release gets fixes. `bin/jolitz-update --check`
shows where a checkout stands.
