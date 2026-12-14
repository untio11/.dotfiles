{
  nixpkgs,
  overlays,
}:
let
  hostname = "Yukomo-Egg";
  username = "untio11";
  base-home-dir = "/Users";
  hm = "${base-home-dir}/${username}/.config/home-manager";
  pre-cfg = pkgs: {
    profile.prompt = "";
    programs = {
      alacritty.enable = true;
      git.settings = {
        user.email = "robin.kneepkens@hotmail.com";
        credential.helper = "${pkgs.git-credential-manager}/bin/git-credential-manager";
      };
      jujutsu.settings = {
        user.email = "robin.kneepkens@hotmail.com";
      };
      zsh = {
        profileExtra = ''
          ## Include some stuff managed by homebrew 😒
          eval "$(/opt/homebrew/bin/brew shellenv)"
        '';
        dirHashes.void = "$HOME/Development/personal/.Void";
      };
      helix = {
        settings.theme = "carbonfox";
        extraPackages = [ pkgs.vscode-langservers-extracted ];
        languages.language-server.nixd.config.nixd.options.darwin.expr =
          "(builtins.getFlake \"${hm}\").darwinConfigurations.\"${hostname}\".options";
      };
    };
    home.sessionVariables = {
      # So I can refer to this from the .Void project.
      OBSIDIAN_PERSONAL_VAULT = "$HOME/Documents/Obsidian/robin-personal-vault";
    };
    home.sessionPath = [
      # Antigravity CLI install location:
      "$HOME/.local/bin"
    ];
    home.packages = with pkgs; [
      jq
      (google-cloud-sdk.withExtraComponents [
        google-cloud-sdk.components.beta
      ])
      # blueutil # CLI bluetooth interface
      wget
      github-cli # gh
      hyperfine # Benchmarking
      watchman # For jujutsu in nixpkgs repo
      nmap
      nodejs_24
    ];
  };
in
rec {
  inherit hostname username base-home-dir;
  system = "aarch64-darwin";
  pkgs = import nixpkgs { inherit system overlays; };
  cfg = pre-cfg pkgs;
  nix-darwin-configuration = { ... }: {
    users.users."${username}" = {
      home = "/Users/${username}";
      description = "Robin Kneepkens";
      ignoreShellProgramCheck = true; # Home Manager takes care of this.
    };
    system = {
      primaryUser = username;
      stateVersion = 6;
      defaults.smb.NetBIOSName = hostname;
    };
    security.pam.services.sudo_local = {
      touchIdAuth = true; # Enable touchID to authenticate sudo.
      reattach = true; # Fix so touchID sudo authentication also works in tmux.
    };

    # Setting this make Nix Darwin ignore all other options inside nixpkgs.
    # Just inherit the version of pkgs we configure via home-manager.
    nixpkgs.pkgs = pkgs;
    nix.enable = false; # Because of determinate Nix.
    environment.systemPackages = with pkgs; [
      jujutsu
      helix
      lsd
      bat
    ];

    homebrew = {
      enable = true; # Allow Nix Darwin to manage homebrew packages. Doesn't install homebrew for us though.
      # Global settings that apply when manually running homebrew:
      global = {
        brewfile = true; # Global `brew bundle` commands will refer to the bundle created by nix-darwin.
      };
      onActivation = {
        autoUpdate = true; # Fetch the newest stable branch of Homebrew's git repo
        upgrade = true; # Upgrade outdated casks, formulae, and App Store apps
        cleanup = "zap";
        extraFlags = [ "--force" ]; # Necessary for "zap" cleanup.
      };
      # brew install --cask ${name}
      casks = [
        "bitwarden"
        "font-fira-mono-nerd-font"
        "antigravity"
        "token-monitor" # Monitor AI Agent token usage
        "zen" # Zen web browser
      ];
      # brew install ${name}
      brews = [
        "direnv" # So it's available in Antigravity
        "tart-guest-agent" # Shared Host/VM clipboard
      ];
      taps = [
        {
          name = "openai/tools";
          trusted = true;
        }
      ];
    };

    # Automatically launch the Tart guest agent for shared clipboard etc.
    launchd.user.agents.tart-guest-agent = {
      serviceConfig = {
        Label = "org.cirruslabs.tart-guest-agent";
        ProgramArguments = [
          "/opt/homebrew/bin/tart-guest-agent"
          "--run-agent"
        ];
        RunAtLoad = true;
        KeepAlive = true;
      };
    };

    networking = {
      hostName = hostname;
      computerName = hostname;
      localHostName = hostname;
    };

    time.timeZone = "Europe/Amsterdam";

    system.defaults = {
      dock = {
        autohide = true;
        autohide-time-modifier = 0.0;
        expose-group-apps = false;
        largesize = 16;
        launchanim = true;
        magnification = false;
        mineffect = "scale";
        minimize-to-application = true;
        mru-spaces = false;
        persistent-apps = [ ];
        show-recents = false;
        tilesize = 47;
        wvous-br-corner = 14; # Quick Note
      };

      NSGlobalDomain = {
        AppleInterfaceStyle = "Dark";
        AppleShowAllExtensions = true;
        AppleShowScrollBars = "WhenScrolling";
        NSAutomaticCapitalizationEnabled = false;
        NSAutomaticPeriodSubstitutionEnabled = false;
        NSAutomaticSpellingCorrectionEnabled = false;
        NSTableViewDefaultSizeMode = 2;
        _HIHideMenuBar = false;
        "com.apple.keyboard.fnState" = true;
        "com.apple.springing.delay" = 0.5;
        "com.apple.springing.enabled" = true;
        "com.apple.swipescrolldirection" = false; # Traditional (non-natural) scrolling
        "com.apple.trackpad.enableSecondaryClick" = true;
        "com.apple.trackpad.forceClick" = true;
        "com.apple.trackpad.scaling" = 0.875;
      };

      finder = {
        AppleShowAllExtensions = true;
        FXDefaultSearchScope = "SCcf"; # Search current folder
        FXPreferredViewStyle = "Nlsv"; # List view
        ShowExternalHardDrivesOnDesktop = false;
        ShowHardDrivesOnDesktop = false;
        ShowPathbar = true;
        ShowRemovableMediaOnDesktop = false;
        ShowStatusBar = false;
      };

      trackpad = {
        ActuationStrength = 1;
        Clicking = true; # Tap to click
        Dragging = true;
        FirstClickThreshold = 1;
        SecondClickThreshold = 1;
        TrackpadRightClick = true;
        TrackpadThreeFingerDrag = false;
        TrackpadThreeFingerTapGesture = 0;
      };

      WindowManager = {
        AppWindowGroupingBehavior = true;
        AutoHide = false;
        EnableStandardClickToShowDesktop = false;
        EnableTiledWindowMargins = false;
        EnableTilingByEdgeDrag = false;
        EnableTilingOptionAccelerator = false;
        EnableTopTilingByEdgeDrag = false;
        GloballyEnabled = false; # Stage Manager off
        HideDesktop = false;
        StandardHideDesktopIcons = true;
      };

      spaces = {
        spans-displays = false; # Displays have separate Spaces
      };

      menuExtraClock = {
        FlashDateSeparators = false;
        ShowAMPM = true;
        ShowDate = 0; # When space allows
        ShowDayOfWeek = true;
        ShowSeconds = false;
      };

      screencapture = {
        target = "clipboard";
      };

      # Extra macOS preferences from your host not wrapped as typed nix-darwin options
      CustomUserPreferences = {
        NSGlobalDomain = {
          AppleActionOnDoubleClick = "Maximize";
          AppleMiniaturizeOnDoubleClick = false;
          AppleScrollerPagingBehavior = 1; # Jump to clicked spot
          AppleSpacesSwitchOnActivate = true;
          AppleWindowTabbingMode = "always";
          AppleLanguages = [
            "en-GB"
            "nl-NL"
          ];
          AppleLocale = "en_NL";
          CGDisableCursorLocationMagnification = true; # Disable shake-to-locate cursor
          NSAutomaticInlinePredictionEnabled = false;
          NSCloseAlwaysConfirmsChanges = false;
          NSQuitAlwaysKeepsWindows = true;
          WebAutomaticSpellingCorrectionEnabled = false;
          NSUserKeyEquivalents = {
            "Emoji & Symbols" = "@."; # Cmd+.
          };
          "com.apple.mouse.linear" = true; # Disable pointer acceleration
          "com.apple.mouse.scaling" = 0.875;
          "com.apple.sound.uiaudio.enabled" = 0; # Disable UI sound effects
        };

        "com.apple.dock" = {
          "no-bouncing" = true;
          enterMissionControlByTopWindowDrag = false;
          showDesktopGestureEnabled = false;
        };

        "com.apple.finder" = {
          NewWindowTarget = "PfHm"; # Home folder
          FinderSpawnTab = false;
          FXPreferredGroupBy = "None";
          FXRemoveOldTrashItems = true;
        };

        "com.apple.AppleMultitouchTrackpad" = {
          DragLock = true;
        };

        "com.apple.driver.AppleBluetoothMultitouch.trackpad" = {
          DragLock = true;
        };

        "com.apple.controlcenter" = {
          AutoHideMenuBarOption = 2; # Auto-hide menu bar in full screen only
        };

        # Dvorak + ABC keyboard layouts & Globe/Fn key = Do Nothing
        # (Usually requires a logout/reboot after darwin-rebuild switch to take effect)
        "com.apple.HIToolbox" = {
          AppleFnUsageType = 0;
          AppleCurrentKeyboardLayoutInputSourceID = "com.apple.keylayout.Dvorak";
          AppleEnabledInputSources = [
            {
              "Bundle ID" = "com.apple.CharacterPaletteIM";
              InputSourceKind = "Non Keyboard Input Method";
            }
            {
              InputSourceKind = "Keyboard Layout";
              "KeyboardLayout ID" = 16300;
              "KeyboardLayout Name" = "Dvorak";
            }
            {
              "Bundle ID" = "com.apple.PressAndHold";
              InputSourceKind = "Non Keyboard Input Method";
            }
          ];
          AppleSelectedInputSources = [
            {
              "Bundle ID" = "com.apple.PressAndHold";
              InputSourceKind = "Non Keyboard Input Method";
            }
            {
              InputSourceKind = "Keyboard Layout";
              "KeyboardLayout ID" = 16300;
              "KeyboardLayout Name" = "Dvorak";
            }
          ];
        };
      };
    };
  };
}
