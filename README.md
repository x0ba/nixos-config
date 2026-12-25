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
| Hill and Sand | Activate Home Manager as the current user | Dry-run Home Manager activation |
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
x86-64 and Sand is ARM64. Install Determinate Nix and clone this repository
to `~/Developer/nixos-config`. Back up any conflicting files before switching,
including the existing login shell at `~/.local/bin/nu`. Keep a Bash
session open during the first activation.

Run `make switch` from this repository on the VPS to activate Home Manager
for the detected host.

## Dotfiles

Home Manager configures Nushell, Atuin, direnv-instant, Jujutsu and
[Starship with the Pure preset](https://starship.rs/presets/pure-preset).
Edit `users/danielx/home-manager.nix` or `users/danielx/jujutsu.toml`, then
run `make switch`. Bash and Fish also use Starship.

On machines migrating from chezmoi, back up the existing Atuin, Jujutsu
and Nushell configs before switching. Move any old direnv-instant and
Oh My Posh scripts out of Nushell's `autoload` and `vendor/autoload`
directories so the shell only loads the Home Manager integrations.
Review any host-specific files separately before retiring the old source.

Home Manager installs Neovim and its providers. Manage `~/.config/nvim`
separately. An existing LazyVim setup that relied on the old generated
`init.lua` needs its own `init.lua` containing `require("config.lazy")`.

## Binary cache

All hosts use Jujutsu from the locked nixpkgs-unstable input and the
nix-community cache for Neovim nightly. Add cache URLs and signing keys
to `extra-substituters` and `extra-trusted-public-keys` in `lib/caches.nix`.
These settings apply system-wide because the Nix daemon ignores signing
keys supplied by untrusted users through `flake.nix`.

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
