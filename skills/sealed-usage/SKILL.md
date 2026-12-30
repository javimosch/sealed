---
name: sealed-usage
description: Use the `sealed` secrets store as an agent - run a command with a secret without reading it, ask the human for a missing one, and understand exit 86 (locked), 90 (no token) and 93 (no desktop). Use when a task needs an API key or password, or a sealed command fails.
---
# sealed

Run `sealed guide` first: it is the full and current reference. This is only the part agents trip on.

- **Token:** read from `SEALED_TOKEN` or `SEALED_TOKEN_FILE`; use the agent token you were given.
  Before a command that needs a token, check that one of the two is set; if neither is, ask the
  human. Without them `sealed` silently uses `~/.sealed/token`, the human token for every secret.
- **Unlock is not a token.** `ls`, `put`, `exec` and `render` still need one (exit 90).
  A new OS user or a copied `sealed.db` has none. Ask the human; do not look for theirs.
- **Never read or ask for a value.** Use `sealed exec --env NAME=path -- cmd`, and `sealed request path --reason "..."` for a missing one.
- **Locked (86):** a human unlocks, after every daemon restart.
- **No desktop (93):** `request` cannot open a window. Show the human the exact command
  `sealed put <name>` to run in their own terminal against the same daemon, without asking for
  the value. When they reply, check that `sealed ls <name>` lists it.
