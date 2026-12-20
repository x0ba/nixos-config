{ lib, pkgs, ... }:

{
  home.username = "daniel";
  home.homeDirectory = "/home/daniel";
  home.stateVersion = lib.mkForce "26.05";
  targets.genericLinux.enable = true;
  programs.home-manager.enable = true;

  # Ubuntu's passwd entry points here, even before the profile is on PATH.
  home.file.".local/bin/nu".source = "${pkgs.nushell}/bin/nu";

  # Keep both Chezmoi sources consistent even when Ubuntu uses umask 0002.
  xdg.configFile."chezmoi/chezmoi.toml".text = "umask = 0o022\n";

  # Set the theme for "oh-my-posh print" when called without --config.
  xdg.configFile."nushell/env.nu".text = ''
    $env.POSH_CONFIG = ($nu.home-dir | path join ".config" "omp.json")
  '';
}
