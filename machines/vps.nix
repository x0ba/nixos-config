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

  # The generated prompt invokes "oh-my-posh print" without --config.
  xdg.configFile."nushell/env.nu".text = ''
    $env.POSH_CONFIG = ($nu.home-dir | path join ".config" "omp.json")
  '';

  # Chezmoi's config.nu sources Atuin here. Oh My Posh writes its own
  # vendor/autoload file and embeds the path to the local executable.
  home.activation.nushellHooks = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p "$HOME/.atuin"
    run ${pkgs.nushell}/bin/nu --no-config-file -c '
      # Oh My Posh calls nu to locate its vendor autoload directory.
      $env.PATH = ($env.PATH | prepend "${pkgs.nushell}/bin")
      ^${pkgs.atuin}/bin/atuin init nu | save -f ~/.atuin/init.nu
      ^${pkgs.oh-my-posh}/bin/oh-my-posh init nu --config ~/.config/omp.json
    '
    run test -s "$HOME/.atuin/init.nu"
    run test -s "$HOME/.local/share/nushell/vendor/autoload/oh-my-posh.nu"
  '';
}
