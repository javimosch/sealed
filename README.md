<p align="center"><img src="docs/icon.svg" width="112" height="112" alt="sealed logo: a wax seal stamped with three asterisks"></p>

# sealed

[Website](https://javimosch.github.io/sealed/)

A small self-hosted secrets store with limited agent tokens, built in
[machin](https://github.com/javimosch/machin).

> **Experimental. No independent security audit. Not for production secrets.**
> `sealed` helps agents use secrets without *accidentally* exposing them. It does
> **not** stop an agent that is deliberately trying to get them.

```console
$ sealed exec --env API_KEY=demo/api-key -- sh -c 'echo "key=$API_KEY"'
key=***
$ sealed exec --env API_KEY=demo/api-key -- sh -c 'printf %s "$API_KEY" | rev'
0987654321-yek-ekaf          # <- the limit, in one line
```

## Ask for a secret without pasting it into chat

```sh
sealed request github/token --reason "to open pull requests"
```

An agent runs this; a desktop window says **"Enter value for secret github/token"**,
shows the reason (marked as unverified), and you paste the value. The agent only
learns that it was stored. Every `sealed` window has a **"Show what I type"**
checkbox, unchecked by default; only the person at the window can tick it.

- creates **new** secrets only; the daemon enforces it, even if the name is created
  while the window is open;
- needs a token that covers the name, and checks everything before opening a window;
- while hidden, the value must be repeated in a second field; when shown, it is
  entered once;
- never asks for your passphrase, and the window says not to type it;
- one window at a time; cancel or 3 minutes without an answer stores nothing (give
  the command a timeout of at least 4 minutes);
- needs a desktop session and `sealed-dialog` (GTK 3) next to `sealed`; without
  them it exits 93 and suggests `sealed put` (see below). Multi-line values must
  come from a file.

This keeps the value out of the chat, **not out of the agent's reach**: the same
token can use it with `exec`. A program on your desktop can fake such a window or
record your typing, so only enter values you expected to be asked for. "Stored"
does not prove that a person typed the value.

### Without a desktop

`request` first asks the daemon whether the name is free and covered by the token.
Then, if no window can be opened, it exits 93 with suggestions for the agent:

1. show you the exact command, `sealed put <name>`, **without asking for the value**;
2. you run it in **your own terminal**, against the same daemon (another daemon or
   `SEALED_URL` is another store);
3. you reply; the agent checks that `sealed ls <name>` lists it, and continues.

Unlike `request`, `put` can replace a secret, after approval. If the secret exists
by the time the agent checks, it should use it, not ask to replace it. To unlock,
run `sealed unlock` in your own terminal on the daemon's machine, for example over
your own SSH session; this is needed after every daemon restart. Remote use has
not been tested.

### Unlock from a desktop window

`sealed unlock --dialog` opens a window headed **"Enter sealed master password to
UNLOCK"**, so an agent can ask you to unlock. Input is hidden unless you tick the
checkbox (anyone, or any program, that can see your screen can then read it). One
attempt per window, and no window opens if it is already unlocked. `sealed` reads the
window itself; the password is not in the command's output.

**This is less careful than terminal unlock.** A program on your desktop can
imitate the window (and the caller can replace it by setting `SEALED_DIALOG`) or
record your typing. If you type your password into a
window an agent opened, do not assume the agent cannot get it. Approvals and
reveal have no dialog.

## A second machine or a second user

`sealed unlock` is not a token. It lets the daemon decrypt; `ls`, `put`, `exec`
and `render` still need a token. Copying `sealed.db` does not copy
`~/.sealed/token`, so on the new side these fail with exit 90,
`missing, unknown or revoked token`.

To run one command there with your own token, without saving it:

```sh
read -rs SEALED_TOKEN && export SEALED_TOKEN   # paste it, press Enter
sealed put app/api-key
unset SEALED_TOKEN
```

For an agent, create a narrow token and give it that. Set your own token first
and unset it afterwards:

```sh
read -rs SEALED_TOKEN && export SEALED_TOKEN   # paste yours, press Enter
sealed token create --kind agent --scope app/
unset SEALED_TOKEN
```

Do not leave your own token in an account that agents run in: it covers every
secret. The copy is a separate store and does not stay in step with the first.

## What it does not protect against

`exec` and `render` run where the caller is, so the daemon sends **plaintext to the
client**. A process holding a token can get any **in-scope** value:

- a command that transforms the value defeats redaction;
- `render` writes the value to a file the caller owns;
- `POST /v1/resolve` with the token returns it directly.

The test suite asserts the first and third.

**An agent running as your user can also read your own token** in
`~/.sealed/token`, which covers every secret, and `sealed` uses it whenever
`SEALED_TOKEN` is unset. Giving such an agent a scoped token does not restrict it.

A process running as the same user can also stop the daemon and imitate it to
capture a typed passphrase, delay `unlock` by exhausting the passphrase throttle
(5 failures per minute), and, with write access to the database, delete rows or
restore old ones (un-revoking a token or reusing a spent approval). Edited and
forged token or approval rows are detected. The audit triggers only prevent
accidental changes. Root can do all of this and read the daemon's memory.

## What it is good for

- keeping keys out of chat transcripts, argv, shell history and logs;
- storing them encrypted instead of in `.env` files;
- limiting a token to a group of secrets, where the holder cannot read your token;
- asking you before a secret is replaced or deleted through `sealed`;
- seeing which token used what.

## Try it

Linux x86_64. Needs [machin](https://github.com/javimosch/machin) **0.146.0 or
later** (`build.sh` checks), a C compiler, and the SQLite and OpenSSL 3
development packages. `curl` is needed for `update`.

`request` and `unlock --dialog` use a second program, `sealed-dialog`.
`./build.sh` builds it when the GTK 3 development files are present
(`libgtk-3-dev`) and skips it otherwise, or with `SEALED_NO_GUI=1`. `sealed`
itself does not link GTK. It runs only the `sealed-dialog` in its own directory,
never one found on `PATH`; `SEALED_DIALOG` replaces it. `sealed install` and
`uninstall` handle both. `sealed update` replaces only `sealed`.

## Download

Each release has `sealed`, `sealed-dialog` and `SHA256SUMS` for Linux x86_64,
built on Ubuntu 22.04: they need **glibc 2.35 or later**, OpenSSL 3, SQLite
(`libsqlite3.so.0`) and `curl`; `sealed-dialog` also needs GTK 3.

```sh
base=https://github.com/javimosch/sealed/releases/latest/download
curl -fsSLO $base/sealed -O $base/sealed-dialog -O $base/SHA256SUMS
sha256sum -c SHA256SUMS && chmod +x sealed sealed-dialog && ./sealed install
```

### Update

```sh
sealed update --check   # exit 5: the latest release differs from this binary
sealed update
```

`update` needs no configuration. It reads `SHA256SUMS` from the latest GitHub
release, downloads `sealed`, and replaces itself only if the checksum matches and
the new binary runs; the old one is kept as `sealed.bak`. Releases up to 0.3.2
cannot do this: download once as above.

- The version is a content hash, so a binary you built yourself always shows an
  update, even if it is newer than the release.
- The checksum comes from the same release as the binary. It catches a damaged or
  swapped download, not a compromised GitHub account or repository.
- A running daemon keeps the old program until you restart it (then `unlock`).
- `sealed-dialog` is not updated. Download it again as above when a release
  changes it.
- `SEALED_SERVER=https://<host>` takes updates from your own
  [cli-update-spec](https://github.com/javimosch/cli-update-spec) server instead.

A release is built by [the release workflow](.github/workflows/release.yml),
which builds twice and compares. To rebuild it yourself, run
`scripts/release-build.sh` in the container image named there.

```sh
./scripts/demo.sh        # throwaway store, fake secret, includes the limit
```

## Use

```sh
./build.sh && ./sealed install       # to ~/.local/bin
sealed init                          # in a terminal: choose a passphrase
sealed daemon start                  # starts LOCKED, also after every restart
sealed unlock

sealed put svc/api-key               # asks twice, input hidden
sealed put svc/ssh-key < keyfile     # multi-line or long values
sealed ls                            # names, never values
sealed exec --env API_KEY=svc/api-key -- ./job.sh
sealed exec --file KEY_FILE=svc/ssh-key -- sh -c 'ssh -i "$KEY_FILE" host'
sealed get svc/api-key --reveal      # needs the passphrase
```

Paste with your terminal's paste (often `Ctrl+Shift+V`). If you pasted from tmux,
delete the buffer afterwards (`tmux delete-buffer`).

**Agent tokens.** Creating one asks for your passphrase and prints it once:

```sh
sealed token create --kind agent --scope svc/ --rate 60
SEALED_TOKEN=sld_... sealed ls       # in the agent's environment
```

When an agent's replace or delete returns exit 85, run the suggested
`sealed approve ap_...`; the agent then repeats the same command within 10 minutes
of its first attempt. `sealed guide` and `sealed help-json` describe everything,
offline.

## Design

| | |
|---|---|
| Values | AES-256-GCM, one data key per version; AAD binds name and version |
| Master key | Argon2id (t=3, 64 MiB, p=1); not written to disk; kept in mlock'd memory and wiped on lock (short-lived working copies are not wiped) |
| Integrity | token and approval rows carry an HMAC under a key derived from the master key |
| Your token | alone, it cannot reveal, overwrite, delete or mint through those commands (it **can** read values through `exec` and `render`) |
| Reveal | human token **and** passphrase at a terminal; never for agent tokens |
| Approvals | single use, 10 minutes, bound to the exact operation; the passphrase is required |
| Daemon | loopback by default, one request at a time, refuses browser and foreign-Host requests; accepts passphrases from loopback peers only |

The client refuses plain HTTP to a non-loopback daemon unless
`SEALED_ALLOW_PLAINTEXT=1`. Use an SSH tunnel for remote use, which is untested.

## What this shows about machin

One program is both the CLI and the daemon: **about 1,700 lines of MFL and 400
lines of C**. It compiles to a stripped binary of about 220 kB, dynamically linked
to glibc, OpenSSL and SQLite.

**The desktop window is MFL too:** [`src/dialog.src`](src/dialog.src), about 200
lines calling GTK 3 directly, with **no C file**. It builds to a second binary of
about 23 kB that links GTK. Two things made that work:

- **No FFI callbacks in machin yet**, so nothing is connected to a GTK signal. The
  program runs the event loop itself, applies the window's state after every event
  and checks every 20 ms. (Handling a whole batch of events first was a bug: queued
  keys acted on stale state.) Buttons
  are toggle buttons, so a click stays visible until it is read.
- **What you type never becomes an MFL string.** `gtk_entry_get_text` is declared
  as returning a `ptr`; C functions compare, scan and print GTK's own buffer. GTK
  and the C library still handle the text, so this is not a guarantee that no copy
  remains in memory.

**From machin's built-ins:** Argon2id, AES-256-GCM, HKDF, HMAC, secure random
bytes, SQLite, TCP sockets, an HTTP client, JSON, and arenas, which free each
daemon request's memory. The daemon has its own small HTTP server and handles one
request at a time, so it shares no state between goroutines.

**In C through the FFI** ([`src/shim.h`](src/shim.h)): hidden terminal input,
running a command without a shell, streaming redaction, starting the window
program, private temporary files,
locked memory and process hardening. This is the most security-sensitive code, so
review it first.

If you write a shim: since machin 0.146.0 a `string` returned by a C function is
copied, so returning `malloc`'d memory leaks it. This shim returns one reusable
buffer and wipes it as soon as MFL has taken a sensitive value. Copies inside MFL
are released with their arena but are not zeroed, so `lock` does not guarantee
that no trace remains in memory.

**Built for agents:** JSON output and typed errors with suggested next steps,
following the [agent-first CLI specs](https://cli-specs.intrane.fr). With
`cli-spec-conformance`: output and guide 19/19, daemon 9/9.

## Network calls

**No telemetry.** Besides your daemon, `sealed` connects out only when you ask:

- **feedback**, only when you run `sealed feedback`: sent to `feedback.intrane.fr`,
  run by the author (override with `FEEDBACK_RELAY`, or set it to `off`). Known
  names and credential-like words are masked, but **a short plain-word secret typed
  into a message would get through**. The command prints what it sent;
- **update**, only when you run `sealed update`: this repository's GitHub releases,
  or `SEALED_SERVER` if set.

## Known gaps

- Update has no passive notice (on purpose: nothing connects out unasked), no
  `VERSION` file, no installer script and no signatures.
- No `export`, master-key rotation, replication, read-only failover, remote
  approval or MCP server.

Other tools cover similar ground, with more features in places. This project is
mainly a demonstration of machin.

## Test

```sh
./build.sh && python3 tests/test_sealed.py    # real daemon, real pseudo-terminal
xvfb-run -a /usr/bin/python3 tests/test_dialog.py    # real window, simulated keys
xvfb-run -a /usr/bin/python3 tests/test_window_e2e.py   # sealed + real window
```

MIT license. See [SECURITY.md](SECURITY.md) to report a vulnerability.
