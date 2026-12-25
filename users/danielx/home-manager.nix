{
  isWSL,
  headless ? false,
  inputs,
  currentSystemName,
  ...
}:

{
  config,
  lib,
  pkgs,
  ...
}:

let
  isDarwin = pkgs.stdenv.isDarwin;
  isLinux = pkgs.stdenv.isLinux;
  gopath = "${config.home.homeDirectory}/Developer/go";

  shellAliases = {
    ga = "git add";
    gc = "git commit";
    gco = "git checkout";
    gcp = "git cherry-pick";
    gdiff = "git diff";
    gl = "git prettylog";
    gp = "git push";
    gs = "git status";
    gt = "git tag";

    jd = "jj desc";
    jf = "jj git fetch";
    jn = "jj new";
    jp = "jj git push";
    js = "jj st";
  }
  // (
    if isLinux && !headless then
      {
        # Two decades of using a Mac has made this such a strong memory
        # that I'm just going to keep it consistent.
        pbcopy = "xclip";
        pbpaste = "xclip -o";
      }
    else
      { }
  );

  # For our MANPAGER env var
  # https://github.com/sharkdp/bat/issues/1145
  manpager = (
    pkgs.writeShellScriptBin "manpager" (
      if isDarwin then
        ''
          sh -c 'col -bx | bat -l man -p'
        ''
      else
        ''
          cat "$1" | col -bx | bat --language man --style plain
        ''
    )
  );
in
{
  imports = [ inputs.direnv-instant.homeModules.direnv-instant ];

  # Home-manager 22.11 requires this be set. We never set it so we have
  # to use the old state version.
  home.stateVersion = "18.09";

  # Disabled for now since we mismatch our versions. See flake.nix for details.
  home.enableNixpkgsReleaseCheck = false;

  xdg.enable = true;

  #---------------------------------------------------------------------
  # Packages
  #---------------------------------------------------------------------

  # Packages I always want installed. Most packages I install using
  # per-project flakes sourced with direnv and nix-shell, so this is
  # not a huge list.
  home.packages = [
    pkgs._1password-cli
    pkgs.asciinema
    pkgs.bat
    pkgs.btop
    pkgs.eza
    pkgs.fd
    pkgs.fzf
    pkgs.gh
    pkgs.htop
    pkgs.jq
    pkgs.lazygit
    pkgs.ripgrep
    pkgs.sentry-cli
    pkgs.tree
    pkgs.watch

    pkgs.gopls
    pkgs.zigpkgs."0.15.2"

    # Cargo is required for some neovim plugins
    pkgs.cargo

    # I use Nix Flakes in all my projects, so it makes sense to
    # install the LSP, linter, and formatter globally
    pkgs.nil
    pkgs.statix
    pkgs.nixfmt

    # Node is required for Copilot.vim
    pkgs.nodejs
  ]
  ++ (lib.optionals
    (!headless && currentSystemName != "mac-studio" && currentSystemName != "macbook-pro")
    [
      # Installed by hand on the VPSes, Mac Studio and MacBook Pro so they can self-update.
      pkgs.claude-code
      pkgs.codex
    ]
  )
  ++ (lib.optionals isDarwin [
    # This is automatically setup on Linux
    pkgs.cachix
    pkgs.gettext
  ])
  ++ (lib.optionals (isLinux && !isWSL && !headless) [
    pkgs.chromium
    pkgs.clang
    pkgs.firefox
    pkgs.rofi
    pkgs.valgrind
    pkgs.zathura
    pkgs.xfce4-terminal
  ]);

  #---------------------------------------------------------------------
  # Env vars and dotfiles
  #---------------------------------------------------------------------

  home.sessionPath = [
    "$HOME/.local/bin"
    "${gopath}/bin"
  ];

  home.sessionVariables = {
    LANG = "en_US.UTF-8";
    LC_CTYPE = "en_US.UTF-8";
    LC_ALL = "en_US.UTF-8";
    EDITOR = "nvim";
    PAGER = "less -FirSwX";
    MANPAGER = "${manpager}/bin/manpager";
  }
  // (
    if isDarwin then
      {
        # See: https://github.com/NixOS/nixpkgs/issues/390751
        DISPLAY = "nixpkgs-390751";
      }
    else
      { }
  );

  home.file = {
    ".gdbinit".source = ./gdbinit;
    ".inputrc".source = ./inputrc;
  };

  xdg.configFile =
    lib.optionalAttrs (!headless) {
      "i3/config".text = builtins.readFile ./i3;
      "rofi/config.rasi".text = builtins.readFile ./rofi;
    }
    // lib.optionalAttrs isDarwin {
      # Rectangle.app. This has to be imported manually using the app.
      "rectangle/RectangleConfig.json".text = builtins.readFile ./RectangleConfig.json;
    }
    // lib.optionalAttrs (isLinux && !headless) {
      "ghostty/config".text = builtins.readFile ./ghostty.linux;
    };

  #---------------------------------------------------------------------
  # Programs
  #---------------------------------------------------------------------

  programs.gpg.enable = !isDarwin;

  programs.bash = {
    enable = true;
    shellOptions = [ ];
    historyControl = [
      "ignoredups"
      "ignorespace"
    ];
    shellAliases = shellAliases;
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  programs.direnv-instant.enable = true;

  programs.fish = {
    enable = true;
    shellAliases = shellAliases;
    interactiveShellInit = ''
      ${builtins.readFile ./config.fish}
      set -g SHELL ${pkgs.fish}/bin/fish
    '';

    plugins =
      map
        (n: {
          name = n;
          src = inputs.${n};
        })
        [
          "fish-fzf"
          "fish-foreign-env"
        ];
  };

  programs.git = {
    enable = true;
    settings = {
      user.name = "Daniel Xu";
      user.email = "hi@danielx.me";
      branch.autosetuprebase = "always";
      color.ui = true;
      core.askPass = ""; # needs to be empty to use terminal for ask pass
      credential.helper = "store"; # want to make this more secure
      github.user = "x0ba";
      push.default = "tracking";
      init.defaultBranch = "main";
      aliases = {
        cleanup = "!git branch --merged | grep  -v '\\*\\|master\\|develop' | xargs -n 1 -r git branch -d";
        prettylog = "log --graph --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(r) %C(bold blue)<%an>%Creset' --abbrev-commit --date=relative";
        root = "rev-parse --show-toplevel";
      };
    };
  };

  programs.go = {
    enable = true;
    env = {
      GOPATH = gopath;
    };
  };

  programs.jujutsu = {
    enable = true;
    settings = builtins.fromTOML (builtins.readFile ./jujutsu.toml);
  };

  programs.alacritty = {
    enable = !isWSL && !headless;

    settings = {
      env.TERM = "xterm-256color";

      key_bindings = [
        {
          key = "K";
          mods = "Command";
          chars = "ClearHistory";
        }
        {
          key = "V";
          mods = "Command";
          action = "Paste";
        }
        {
          key = "C";
          mods = "Command";
          action = "Copy";
        }
        {
          key = "Key0";
          mods = "Command";
          action = "ResetFontSize";
        }
        {
          key = "Equals";
          mods = "Command";
          action = "IncreaseFontSize";
        }
        {
          key = "Subtract";
          mods = "Command";
          action = "DecreaseFontSize";
        }
      ];
    };
  };

  programs.kitty = {
    enable = !isWSL && !headless;
    extraConfig = builtins.readFile ./kitty;
  };

  programs.i3status = {
    enable = isLinux && !isWSL && !headless;

    general = {
      colors = true;
      color_good = "#8C9440";
      color_bad = "#A54242";
      color_degraded = "#DE935F";
    };

    modules = {
      ipv6.enable = false;
      "wireless _first_".enable = false;
      "battery all".enable = false;
    };
  };

  programs.neovim = {
    enable = true;
    package = inputs.neovim-nightly-overlay.packages.${pkgs.stdenv.hostPlatform.system}.default;
    withPython3 = true;
    withRuby = true;
    # Keep ~/.config/nvim independent of Home Manager.
    sideloadInitLua = true;
  };

  programs.npm = {
    enable = isLinux;
  };

  programs.atuin = {
    enable = true;
    settings = {
      search_mode = "daemon-fuzzy";
      enter_accept = true;
      sync.records = true;
      daemon = {
        enabled = true;
        autostart = true;
      };
      threads.enabled = true;
    };
  };

  programs.nushell = {
    enable = true;
    settings = {
      show_banner = false;
      highlight_resolved_externals = true;
    };
    environmentVariables = {
      inherit (config.home.sessionVariables) EDITOR;
      # A login Nu doesn't source the POSIX profile.
      PATH = lib.hm.nushell.mkNushellInline ''
        $env.PATH | prepend [
          "${config.home.homeDirectory}/.local/bin"
          "${config.home.homeDirectory}/.opencode/bin"
          "${config.home.profileDirectory}/bin"
          "/nix/var/nix/profiles/default/bin"
          ${lib.optionalString isDarwin ''"/run/current-system/sw/bin" "/opt/homebrew/bin" "/opt/homebrew/sbin"''}
        ] | uniq
      '';
    };
  };

  programs.starship = {
    enable = true;
    presets = [ "pure-preset" ];
  };

  # macOS and the Ubuntu hosts already provide an SSH agent.
  services.ssh-agent.enable = isWSL;

  services.gpg-agent = {
    enable = isLinux;
    pinentry.package = pkgs.pinentry-tty;

    # cache the keys forever so we don't get asked for a password
    defaultCacheTtl = 31536000;
    maxCacheTtl = 31536000;
  };

  xresources.extraConfig = lib.mkIf (!headless) (builtins.readFile ./Xresources);

  # Make cursor not tiny on HiDPI screens
  home.pointerCursor = lib.mkIf (isLinux && !isWSL && !headless) {
    name = "Vanilla-DMZ";
    package = pkgs.vanilla-dmz;
    size = 128;
    x11.enable = true;
  };
}
