{ lib, pkgs, ... }:

{
  home.username = "daniel";
  home.homeDirectory = "/home/daniel";
  home.stateVersion = lib.mkForce "26.05";
  targets.genericLinux.enable = true;
  programs.home-manager.enable = true;

  # Ubuntu's passwd entry points here, even before the profile is on PATH.
  home.file.".local/bin/nu".source = "${pkgs.nushell}/bin/nu";
}
