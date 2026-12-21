{
  nixpkgs,
  overlays,
}:
let
  hostname = "Yukomo";
  username = "robin.kneepkens";
  base-home-dir = "/Users";
  hm = "${base-home-dir}/${username}/.config/home-manager";
  pre-cfg = pkgs: {
    profile.prompt = "";
    programs = {
      git.settings = {
        user.email = "robin@skunk.team";
        credential.helper = "${pkgs.git-credential-manager}/bin/git-credential-manager";
      };
      jujutsu.settings = {
        user.email = "robin@skunk.team";
        aliases = {
          # TODO: Some script/alias to automate checking out for review.
          # Needs to:
          # - checkout a branch/bookmark: jj new <bookmark>
          # - start tracking it: jj b track <bookmark>
          # - start tracking in git: git branch --set-upstream-to=origin/<bookmark> <bookmark>
          # - check out the branch in git: git checkout <bookmark>
          #
          # After jj starts tracking, we can use the `jj git_branch` alias.
        };
      };
      zsh = {
        profileExtra = ''
          nxtm() { nx run-many -t test -p \"$1\" --parallel=1 --skip-nx-cache; };

          ## Include some stuff managed by homebrew 😒
          eval "$(/opt/homebrew/bin/brew shellenv)"

          ## Run agy-personal vm as detached process.
          agy-personal() {
            nohup tart run \
              --dir=personal:~/Development/personal \
              --dir=Obsidian:$OBSIDIAN_PERSONAL_VAULT \
              antigravity-personal >/dev/null 2>&1 &!
          }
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
      chez # Scheme interpreter for SICP (book)
      p7zip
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
    ids.gids.nixbld = 30000; # Because I have an older, manual Nix install that uses this range of IDs.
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
    nix = {
      # package = pkgs.nix; # Use the Nix version as pinned by the home-manager flake.
      nixPath = [ "nixpkgs=${nixpkgs}" ];
      gc = {
        # Automatically run garbage collection every month.
        automatic = true;
        interval = [
          {
            Day = 1; # 1st of every month
            Hour = 3; # 03:15
            Minute = 15;
          }
        ];
      };
      settings = {
        sandbox = true;
        max-jobs = "auto"; # Set the maximum allowed number of parallel builders equal to #cores on host machine.
        fallback = true; # Automatically fall back to locally building if binary substitution fails.
        trusted-users = [ username ]; # So devenv can manage cachix cache for me.
        experimental-features = [
          "nix-command" # Enable new-style nix (nix <subcommand> instead of nix-subcommand). Necessary for flakes.
          "flakes" # The MVP
          "auto-allocate-uids" # So builds stop giving warnings?
        ];
      };
    };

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
        "1password"
        "1password-cli"
        "bitwarden"
        {
          name = "alacritty";
          args.no_quarantine = true;
        }
        "docker-desktop"
        {
          # Three finger tap for scroll-wheel click.
          name = "middleclick";
          args.no_quarantine = true;
        }
        "obsidian"
        "rectangle" # Windows-like keyboard shortcuts for resizing windows. Import other/RectangleConfig.json
        "karabiner-elements" # Rebinding caps-lock to backspace. See other/karabiner.json
        "syncthing-app"
        "visual-studio-code"
        "font-fira-mono-nerd-font"
        "font-hack-nerd-font"
        "localsend"
        "antigravity"
        "stremio"
        "wifiman" # Unifi tool, use for Teleport Wireguard VPN.
        "token-monitor" # Monitor AI Agent token usage
        "zen" # Zen web browser
      ];
      # brew install ${name}
      brews = [
        "pulumi" # TODO: Uninstall when usr flake merges pulumi-bin fix.
        "duti" # Open markdown in chrome: `duti -s com.google.Chrome md`
        "direnv" # So it's available in Antigravity
        "tart"
      ];
      taps = [
        {
          # TODO: Probably also remove this when I remove global pulumi.
          name = "pulumi/tap";
          trusted = true;
        }
        {
          name = "openai/tools";
          trusted = true;
        }
      ];
    };

    networking = {
      hostName = hostname;
      computerName = hostname;
      localHostName = hostname;
    };

    time.timeZone = "Europe/Amsterdam";

    # Verhoog de TCP listen-backlog van macOS's default (128) naar de Linux-default (4096),
    # zodat lokale proxies (zoals nx-remotecache-gcs bij Nx 23's bulk remote-cache lookups)
    # geen ECONNRESET teruggeven op grote bursts (>128 gelijktijdige connecties).
    launchd.daemons.sysctl-somaxconn = {
      serviceConfig = {
        ProgramArguments = [
          "/usr/sbin/sysctl"
          "-w"
          "kern.ipc.somaxconn=4096"
        ];
        RunAtLoad = true;
      };
    };

    # TODO: Migrate current system settings that I once manually set before Nix-darwin.
    # For migrating other system settings, consider `system.defaults.CustomUserPreferences`.
    # Inspecting current system settings: `defaults <domain>`
    # Some other potentially relevant options (non-exhaustive):
    # - system.defaults.screencapture
    # - system.defaults.finder
    # - system.defaults.dock
    # See https://nix-darwin.github.io/nix-darwin/manual/index.html for more options.
  };
}
