# Configure caches system-wide. The daemon rejects signing keys supplied
# by a flake running as an untrusted user.
let
  extra-substituters = [ "https://nix-community.cachix.org" ];
  extra-trusted-public-keys = [
    "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
  ];
in {
  settings = { inherit extra-substituters extra-trusted-public-keys; };

  # Bootstrap Determinate Nix before the first build, without fetching inputs.
  file = builtins.toFile "nix-community.conf" ''
    extra-substituters = ${toString extra-substituters}
    extra-trusted-public-keys = ${toString extra-trusted-public-keys}
  '';
}
