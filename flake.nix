{
  description = "daniel's nix configs";

  inputs = {
    # Pin our primary nixpkgs repository. This is the main nixpkgs repository
    # we'll use for our configurations. Be very careful changing this because
    # it'll impact your entire system.
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";

    # Used to get ibus 1.5.29 which has some quirks we want to test.
    nixpkgs-old-ibus.url = "github:nixos/nixpkgs/e2dd4e18cc1c7314e24154331bae07df76eb582f";

    # We use the unstable nixpkgs repo for some packages.
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixpkgs-unstable";

    # Build a custom WSL installer
    nixos-wsl.url = "github:nix-community/NixOS-WSL";
    nixos-wsl.inputs.nixpkgs.follows = "nixpkgs";

    # https://github.com/cpick/nix-rosetta-builder
    nix-rosetta-builder.url = "github:cpick/nix-rosetta-builder";
    nix-rosetta-builder.inputs.nixpkgs.follows = "nixpkgs";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    direnv-instant = {
      url = "github:Mic92/direnv-instant";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    determinate = {
      url = "https://flakehub.com/f/DeterminateSystems/determinate/3";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    darwin = {
      url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # I think technically you're not supposed to override the nixpkgs
    # used by neovim but recently I had failures if I didn't pin to my
    # own. We can always try to remove that anytime.
    neovim-nightly-overlay = {
      url = "github:nix-community/neovim-nightly-overlay";
    };

    # Other packages
    zig.url = "github:mitchellh/zig-overlay";

    # Non-flakes
    theme-bobthefish.url = "github:oh-my-fish/theme-bobthefish/e3b4d4eafc23516e35f162686f08a42edf844e40";
    theme-bobthefish.flake = false;
    fish-fzf.url = "github:jethrokuan/fzf/24f4739fc1dffafcc0da3ccfbbd14d9c7d31827a";
    fish-fzf.flake = false;
    fish-foreign-env.url = "github:oh-my-fish/plugin-foreign-env/dddd9213272a0ab848d474d0cbde12ad034e65bc";
    fish-foreign-env.flake = false;
  };

  outputs =
    { nixpkgs, ... }@inputs:
    let
      # Overlays is the list of overlays we want to apply from flake inputs.
      overlays = [
        inputs.zig.overlays.default

        (
          _final: prev:
          let
            system = prev.stdenv.hostPlatform.system;
            unstable = import inputs.nixpkgs-unstable {
              inherit system;
              config.allowUnfree = true;
            };
          in
          {
            # gh CLI on stable has bugs.
            gh = unstable.gh;

            # Want the latest version of these
            claude-code = unstable.claude-code;
            codex = unstable.codex;
            nushell = unstable.nushell;
            jujutsu = unstable.jujutsu;
            atuin = unstable.atuin;

            ibus = prev.ibus;
            ibus_stable = prev.ibus;
            ibus_1_5_29 = inputs.nixpkgs-old-ibus.legacyPackages.${system}.ibus;
            ibus_1_5_31 = unstable.ibus;
          }
          // prev.lib.optionalAttrs prev.stdenv.isLinux {
            # Neovim nightly renamed its desktop file to org.neovim.nvim.desktop.
            wrapNeovimUnstable = unstable.wrapNeovimUnstable;
            # Generate a prompt compatible with Nushell's string CMD_DURATION_MS.
            oh-my-posh = unstable.oh-my-posh;
          }
        )
      ];

      mkSystem = import ./lib/mksystem.nix {
        inherit overlays nixpkgs inputs;
      };
    in
    {
      homeConfigurations =
        nixpkgs.lib.mapAttrs
          (
            currentSystemName: system:
            inputs.home-manager.lib.homeManagerConfiguration {
              pkgs = import nixpkgs {
                inherit system overlays;
                config.allowUnfree = true;
              };
              modules = [
                (import ./users/danielx/home-manager.nix {
                  inherit inputs currentSystemName;
                  isWSL = false;
                  headless = true;
                })
                ./machines/vps.nix
              ];
            }
          )
          {
            hill = "x86_64-linux";
            sand = "aarch64-linux";
          };

      devShells =
        nixpkgs.lib.genAttrs
          [
            "aarch64-darwin"
            "aarch64-linux"
            "x86_64-linux"
          ]
          (
            system:
            let
              pkgs = nixpkgs.legacyPackages.${system};
            in
            {
              default = pkgs.mkShellNoCC {
                packages = with pkgs; [
                  git
                  gnumake
                  # Ubuntu's /etc/ssh/ssh_config enables GSSAPIAuthentication.
                  (if stdenv.isLinux then opensshWithKerberos else openssh)
                  rsync

                  nixfmt
                  statix
                  deadnix
                ];
              };
            }
          );

      nixosConfigurations.wsl = mkSystem "wsl" {
        system = "x86_64-linux";
        user = "danielx";
        wsl = true;
      };

      darwinConfigurations.macbook-pro = mkSystem "macbook-pro" {
        system = "aarch64-darwin";
        user = "danielx";
        darwin = true;
      };

      darwinConfigurations.mac-studio = mkSystem "mac-studio" {
        system = "aarch64-darwin";
        user = "danielx";
        darwin = true;
      };

      darwinConfigurations.mac-mini = mkSystem "mac-mini" {
        system = "aarch64-darwin";
        user = "danielx";
        darwin = true;
      };
    };
}
