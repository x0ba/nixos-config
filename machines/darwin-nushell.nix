# Makes Nushell the login shell. Import this from a machine's config.
{ lib, pkgs, ... }: {
  # nix-darwin only changes the shell of users it knows about, so
  # danielx has to be a known user. The uid/gid match the account the
  # macOS installer creates for the first user.
  users.knownUsers = [ "danielx" ];
  users.users.danielx = {
    uid = 501;
    shell = lib.mkForce pkgs.nushell;
  };
  environment.shells = lib.mkAfter [ pkgs.nushell ];

  # Login shells look in Application Support before XDG_CONFIG_HOME is set.
  home-manager.users.danielx = { config, ... }: {
    home.file."Library/Application Support/nushell".source =
      config.lib.file.mkOutOfStoreSymlink config.programs.nushell.configDir;
  };
}
