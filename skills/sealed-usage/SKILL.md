---
name: sealed-usage
description: Use the `sealed` secrets store as an agent - run a command with a secret without reading it, ask the human for a missing one, and understand exit 86 (locked), 90 (no token) and 93 (no desktop). Use when a task needs an API key or password, or a sealed command fails.
---
# sealed

Run `sealed guide` first: it is the full and current reference. This is only the part agents trip on.

- **Token:** read from `SEALED_TOKEN` or `SEALED_TOKEN_FILE`; use the agent token you were given.
- **Unlock is not a token.** `ls`, `put`, `exec` and `render` still need one (exit 90).
  A new OS user or a copied `sealed.db` has none. Ask the human; do not look for theirs.
- **Never read or ask for a value.** Use `sealed exec --env NAME=path -- cmd`, and `sealed request path --reason "..."` for a missing one.
- **Locked (86):** a human unlocks, after every daemon restart.
