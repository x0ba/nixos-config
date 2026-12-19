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
name, activates Home Manager and runs `chezmoi apply`. Activation generates
Atuin's `~/.atuin/init.nu` and Oh My Posh's Nushell vendor autoload script
using the installed tools. Start a new Nushell session to load the changes.
