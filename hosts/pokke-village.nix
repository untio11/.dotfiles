{
  nixpkgs,
  overlays,
}:
let
  hostname = "pokke-village";
  username = "untio11";
  base-home-dir = "/home";
  hm = "${base-home-dir}/${username}/.config/home-manager";
  cfg = {
    profile.prompt = "";
    programs = {
      git.settings = {
        user.email = "robin.kneepkens@hotmail.com";
        credential.helper = "/mnt/c/Program\\ Files/Git/mingw64/bin/git-credential-manager.exe";
      };
      jujutsu.settings = {
        user.email = "robin.kneepkens@hotmail.com";
      };
      zsh = {
        dirHashes.void = "$HOME/Development/.Void";
        shellAliases = {
          subl = "/mnt/c/Program\\ Files/Sublime\\ Text/subl.exe";
          explorer = "/mnt/c/Windows/explorer.exe";
        };
      };
      helix = {
        settings.theme = "flexoki_dark";
        languages.language-server.nixd.config.nixd.options.nixos.expr =
          "(builtins.getFlake \"${hm}\").nixosConfigurations.\"${hostname}\".options";
      };
    };
    home.sessionVariables = {
      # So I can refer to this from the .Void project.
      OBSIDIAN_PERSONAL_VAULT = "/mnt/d/Obsidian/robin-personal-vault";
    };
  };
in
rec {
  system = "x86_64-linux";
  pkgs = import nixpkgs { inherit system overlays; };
  inherit
    cfg
    hostname
    username
    base-home-dir
    ;
  # NixOS Module
  nixos-configuration = { ... }: {
    nixpkgs.pkgs = pkgs;
    networking.hostName = hostname;
    wsl = {
      enable = true;
      defaultUser = username;
      startMenuLaunchers = true;
    };

    nix = {
      settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        trusted-users = [ username ];
      };
      gc = {
        # Automatically run garbage collection every month.
        automatic = true;
        dates = "monthly";
      };
    };

    environment.systemPackages = with pkgs; [
      helix
      lsd
      bat
      git
      wget
    ];

    programs = {
      nix-ld.enable = true;
      zsh.enable = true;
    };

    time.timeZone = "Europe/Amsterdam";
    users.users = {
      root = {
        # Otherwise I get an error when logging in as root.
        extraGroups = [ "root" ];
      };
      # untio11
      "${username}" = {
        home = "${base-home-dir}/${username}";
        shell = pkgs.zsh;
      };
    };

    system.stateVersion = "23.11";
  };
}
