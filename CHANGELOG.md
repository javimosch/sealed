# Changelog

`sealed` is experimental, has had no independent security audit, and does not stop
an agent that is deliberately trying to get a secret.

## 0.3.3 — 2026-12-30

### Added
- Releases ship Linux x86_64 `sealed`, `sealed-dialog` and `SHA256SUMS`, built
  reproducibly on Ubuntu 22.04 (glibc 2.35 or later).

### Changed
- `sealed update` works with no configuration: it updates from the latest GitHub
  release, after verifying its checksum. `SEALED_SERVER` still overrides.
- Updates take a lock, ignore `~/.curlrc`, and note that `sealed-dialog` was not
  changed.

### Upgrading
Download this release once (see the README), then use `sealed update`. Restart the
daemon afterwards.

## 0.3.2 — 2026-12-30

### Changed
- The exit 90 error says that unlocking gives no token, why a new user or a copied
  store has none, and what an agent should do.
- `guide`, the README and a new `skills/sealed-usage` skill explain the same.

## 0.3.1 — 2026-11-27

### Changed
- `request` asks the daemon about the name before checking for a desktop. Without
  a daemon, locked, out of scope or already existing, you now get that error rather
  than exit 93.
- Exit 93 suggests the whole fallback: which command a person runs, where, never to
  ask for the value, and how to check the result.
- `guide` and the README explain headless use, including that `put` can replace.

## 0.3.0 — 2026-11-27

### Changed
- The desktop window is now written in MFL (`src/dialog.src`), calling GTK 3
  directly, in place of the embedded Python script. Python is no longer needed to
  build or run `sealed`.
- It is a second program, `sealed-dialog`, which `sealed` looks for only in its
  own directory. `install` and `uninstall` handle both; `update` replaces only
  `sealed`.
- What is typed in a window never becomes an MFL string.
- **machin 0.146.0 or later is required**, and `build.sh` checks it.

### Fixed
- The new window applies its state after every event. Without this (found by CI
  before the release), keys queued while it was busy could leave Enter ignored, or
  leave OK pressed so that it submitted later by itself.
- With machin 0.146.0, which copies strings returned by C, the C shim would have
  left unfreed, unwiped copies of typed and piped values. It now returns one
  buffer and wipes it.

### Upgrading
Install GTK 3 development files (`libgtk-3-dev`) for the windows, rebuild, and run
`./sealed install` again so both programs are placed together.

## 0.2.0 — 2026-11-27

### Added
- `sealed request <name> [--reason ...]`: an agent asks, and a person types a new
  secret in a desktop window. It creates new secrets only.
- `sealed unlock --dialog`: unlock from a desktop window. This is less careful than
  terminal unlock, because a window can be imitated.
- A "Show what I type" checkbox on every window, off by default. The windows need
  GTK 3 and `python3-gi`.
- Exit code 93 (`no_dialog`).

### Fixed
- `guide` now warns that without `SEALED_TOKEN` or `SEALED_TOKEN_FILE`, the
  all-access token in `~/.sealed/token` is used. It also covers token setup, a
  stopped daemon, and the limits of feedback masking.
- `help-json` lists `SEALED_DIALOG`.

### Upgrading
Rebuild, then restart the daemon and unlock it again. The store format is
unchanged.

## 0.1.0 — 2026-11-27

First public version (commit `923b744`, not tagged).
