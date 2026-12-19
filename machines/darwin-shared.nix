{ config, lib, pkgs, ... }: {
  # We use proprietary software on this machine
  nixpkgs.config.allowUnfree = true;

  # Determinate owns nix.conf. Its module disables nix-darwin's Nix
  # management and writes our settings to nix.custom.conf.
  determinateNix = {
    enable = true;
    customSettings = (import ../lib/caches.nix).settings;
    shellCompletions.enable = false;
  };

  # Leave Determinate's native Linux builder configuration alone.
  environment.etc."determinate/config.json".enable = false;

  # Let nix-darwin back up only the stock installer file and the same
  # file with our bootstrap include. Other local settings need review.
  environment.etc."nix/nix.custom.conf".knownSha256Hashes = [
    "3bd68ef979a42070a44f8d82c205cfd8e8cca425d91253ec2c10a88179bb34aa"
    "b99bb7c6d556e1d05e5fcc801169445550abca827fbde7010cc1d7a36b463687"
  ];

  # zsh is the default shell on Mac and we want to make sure that we're
  # configuring the rc correctly with nix-darwin paths.
  programs.zsh.enable = true;
  programs.zsh.shellInit = ''
    # Nix
    if [ -e '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh' ]; then
      . '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh'
    fi
    # End Nix
    '';

  programs.fish.enable = true;
  programs.fish.shellInit = ''
    # Nix
    if test -e '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish'
      source '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish'
    end
    # End Nix
    '';

  # Keep paths inherited from GUI terminals after Nix's configured paths.
  environment.systemPath = lib.mkAfter [ "\${PATH:-/usr/bin:/bin}" ];

  environment.shells = with pkgs; [ bashInteractive zsh fish ];
  environment.systemPackages = with pkgs; [
    cachix
  ];
}
