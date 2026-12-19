# Nix system configurations

With Nix flakes enabled, run `nix develop` on Apple Silicon macOS,
ARM64 Linux, or x86-64 Linux. The shell provides Git, GNU Make, OpenSSH,
rsync, nixfmt, statix, and deadnix.

Run `make check` inside the shell to evaluate all machine configurations
without building or activating them. For a one-off check, run
`nix develop -c make check`.

## Switching hosts

Run `make switch` on the machine you want to update. `make apply` is an
alias. Use `make build` to build without activating, or `make -n switch`
to preview the selected commands.

| Host | `make switch` | `make test` |
| --- | --- | --- |
| MacBook Pro, Mac Studio, Mac mini | Switch with nix-darwin | Run nix-darwin's activation checks |
| Hill and Sand | Apply Home Manager and Chezmoi as the current user | Dry-run Home Manager and Chezmoi |
| NixOS on WSL | Switch with `nixos-rebuild` | Temporarily activate with `nixos-rebuild test` |

macOS uses the Bonjour name, Linux uses the short hostname, and WSL uses
its environment or kernel release. For a new or renamed host, override
the selection with, for example, `make switch NIXNAME=mac-mini`.

To bootstrap another Mac, run `make darwin/copy NIXADDR=mac-mini.local`
from a Mac with a working builder. When using an IP address or SSH alias,
also set `NIXNAME` to the destination configuration. To create a WSL
installer, run `make wsl` on x86-64 Linux. It writes `nixos.wsl`.

## Hill and Sand

These Ubuntu machines use standalone Home Manager as `daniel`. Hill is
x86-64 and Sand is ARM64. Install Determinate Nix, clone this repository
to `~/Developer/nixos-config` and clone `x0ba/chezmoi-dots` to
`~/.local/share/chezmoi`. Back up any conflicting files before switching,
including the existing login shell at `~/.local/bin/nu`. Keep a Bash
session open during the first activation.

Run `make switch` from this repository on the VPS. It selects the host by
name, applies the Chezmoi prompt theme, activates Home Manager and runs
`chezmoi apply` for the remaining files. Activation generates
Atuin's `~/.atuin/init.nu` and Oh My Posh's Nushell vendor autoload script
using the installed tools. Start a new Nushell session to load the changes.

For existing VPS-specific files kept outside Git, use
`chezmoi -S ~/.local/share/chezmoi-host managed` to list them and
`chezmoi -S ~/.local/share/chezmoi-host verify` to compare them.

## Binary cache

All hosts use Jujutsu from the locked nixpkgs-unstable input. The flake
advertises the nix-community cache for Neovim nightly. Accept the two
flake settings when prompted, or use `--accept-flake-config` for this
checkout. A multi-user daemon must also trust the cache system-wide.

Add cache URLs and signing keys to `nixConfig.extra-substituters` and
`nixConfig.extra-trusted-public-keys` in `flake.nix`. `lib/caches.nix` reads
these two lists for every host.

On a fresh Determinate Nix installation (macOS, Hill or Sand), run
`make cache` before the first build. It installs a cache include and restarts
the daemon. Finish any running builds before restarting the daemon.

- **macOS** — `make switch` uses Determinate's nix-darwin module to manage
  `/etc/nix/nix.custom.conf`. The first switch backs up the recognized
  installer file, with or without our cache include. If activation stops
  because of other local settings, migrate those settings to
  `determinateNix.customSettings` before moving the file aside and retrying.
  After changing caches, run `make switch` followed by `make cache`. Once
  nix-darwin owns the file, `make cache` only restarts the daemon.
- **NixOS / WSL** — `make switch` applies the caches through `nix.settings`.
- **Hill and Sand** — rerun `make cache` after changes to update the include.

Check the result with `nix config show substituters` and
`nix config show trusted-public-keys`.
