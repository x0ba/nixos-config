{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ./darwin-shared.nix
    ./darwin-nushell.nix
  ];

  # Set in Sept 2024 as part of the macOS Sequoia release.
  system.stateVersion = 5;

  # This makes it work with the Determinate Nix installer
  ids.gids.nixbld = 30000;

  # Desktop apps. Shared apps are in users/danielx/darwin.nix.
  homebrew.casks = [
    "claude"
    "cleanshot"
    "discord"
    "notion-calendar"
    "grok-bot"
    "grok-build-app"
    "granola"
    "chatgpt"
    "zoom"
    "opencode-desktop"
    "paper-design"
    "google-chrome"
    "t3-code@nightly"
    "notion"
    "raycast-agents"
    "imageoptim"
    "monodraw"
    "raycast"
    "rectangle"
    "slack"
    "rex-app"
    "ghostty"
    "visual-studio-code"
    "spotify"
  ];

  # Enable the Linux builder so we can run Linux builds on our Mac.
  # This can be debugged by running `sudo ssh linux-builder`
  nix.linux-builder = {
    enable = false;
    ephemeral = true;
    maxJobs = 4;
    config = (
      { pkgs, ... }: {
        # Make our builder beefier since we're on a beefy machine.
        virtualisation = {
          cores = 6;
          darwin-builder = {
            diskSize = 100 * 1024; # 100GB
            memorySize = 16 * 1024; # 16GB
          };
        };

        # Add some common debugging tools we can see whats up.
        environment.systemPackages = [
          pkgs.htop
        ];
      }
    );
  };
}
