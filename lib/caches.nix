# Flake metadata must be literal. Read just the cache settings from it so
# other flake options never become system-wide settings.
let
  inherit ((import ../flake.nix).nixConfig) extra-substituters extra-trusted-public-keys;
in {
  settings = { inherit extra-substituters extra-trusted-public-keys; };

  # Bootstrap Determinate Nix before the first build, without fetching inputs.
  file = builtins.toFile "nix-community.conf" ''
    extra-substituters = ${toString extra-substituters}
    extra-trusted-public-keys = ${toString extra-trusted-public-keys}
  '';
}
