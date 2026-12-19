# Nix system configurations

With Nix flakes enabled, run `nix develop` on Apple Silicon macOS,
ARM64 Linux, or x86-64 Linux. The shell provides Git, GNU Make, OpenSSH,
rsync, nixfmt, statix, and deadnix.

Run `make check` inside the shell to evaluate all machine configurations
without building or activating them. For a one-off check, run
`nix develop -c make check`.

## Hill and Sand

These Ubuntu machines use standalone Home Manager as `daniel`. Hill is
x86-64 and Sand is ARM64. Install Determinate Nix, clone this repository
to `~/Developer/nixos-config` and clone `x0ba/chezmoi-dots` to
`~/.local/share/chezmoi`. Back up any conflicting files before switching,
including the existing login shell at `~/.local/bin/nu`. Keep a Bash
session open during the first activation.

Run `make apply` from this repository on the VPS. It selects the host by
name, applies the Chezmoi prompt theme, activates Home Manager and runs
`chezmoi apply` for the remaining files. Activation generates
Atuin's `~/.atuin/init.nu` and Oh My Posh's Nushell vendor autoload script
using the installed tools. Start a new Nushell session to load the changes.

## Binary cache

All hosts use Jujutsu from the locked nixpkgs-unstable input. The flake
advertises the nix-community cache for Neovim nightly. Accept the two
flake settings when prompted, or use `--accept-flake-config` for this
checkout. A multi-user daemon must also trust the cache system-wide.

On a fresh Determinate Nix installation (macOS, Hill or Sand), run
`make cache` once before building. This adds an include to
`/etc/nix/nix.custom.conf` and restarts the daemon, so finish other builds
first. NixOS manages the settings directly. Darwin activation also installs
the include for future daemon starts. Check with `nix config show substituters`.

For existing VPS-specific files kept outside Git, use
`chezmoi -S ~/.local/share/chezmoi-host managed` to list them and
`chezmoi -S ~/.local/share/chezmoi-host verify` to compare them.
