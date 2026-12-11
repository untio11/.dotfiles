{
  nixpkgs,
  overlays,
}:
let
  hostname = "Seliana";
  username = "untio11";
  base-home-dir = "/home";
  hm = "${base-home-dir}/${username}/.config/home-manager";
  pre-cfg = pkgs: {
    #    󰗮   󱒄 󱖳 󰨑
    profile.prompt = "";
    home.sessionVariables = {
      # So I can use `sudo sops edit` from Seliana.
      SOPS_AGE_KEY_CMD = "sudo ${pkgs.ssh-to-age}/bin/ssh-to-age -private-key -i /etc/ssh/ssh_host_ed25519_key";
    };
    programs.git.settings = {
      user.email = "robin.kneepkens@hotmail.com";
      credential = {
        helper = "${pkgs.gh}/bin/gh auth git-credential";
      };
    };
    programs.jujutsu.settings = {
      user.email = "robin.kneepkens@hotmail.com";
    };
    programs.helix = {
      settings.theme = "flexoki_dark";
      languages.language-server.nixd.config.nixd.options.nixos.expr =
        "(builtins.getFlake \"${hm}\").nixosConfigurations.\"${hostname}\".options";
    };
    # From the zen-browser flake/homeModule.
    programs.zen-browser = {
      enable = true;
      setAsDefaultBrowser = true;
    };
  };
in
rec {
  system = "x86_64-linux";
  pkgs = import nixpkgs {
    inherit system overlays;
    config.allowUnfree = true;
  };
  cfg = pre-cfg pkgs;
  inherit hostname username base-home-dir;
  userConfigDir = "${base-home-dir}/${username}/.config";
  nixos-configuration =
    {
      lib,
      ...
    }:
    {
      imports = [
        ./hardware-configuration.nix
        ./disko.nix
      ];

      sops = {
        defaultSopsFile = ../../secrets/secrets.yaml;
        defaultSopsFormat = "yaml";
        age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
        # TODO: Update password
        # secrets."untio11_gathering_hub_password_hash".neededForUsers = true;
      };

      programs.niri.enable = true;
      programs.noctalia.systemd.enable = true;

      security.rtkit.enable = true;
      security.pam.services.swaylock = { };
      # Audio
      services.pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;
        # Disable power saving on audio devices after idle time to prevent
        # crackling/popping.
        wireplumber.extraConfig."99-disable-suspend" = {
          "monitor.alsa.rules" = [
            {
              matches = [
                { "node.name" = "~alsa_input"; }
                { "node.name" = "~alsa_output"; }
              ];
              actions.update-props = {
                "session.suspend-timeout-seconds" = 0;
              };
            }
          ];
        };
      };
      hardware.bluetooth = {
        enable = true;
        powerOnBoot = true;
      };
      services.gnome.gnome-keyring.enable = true;
      programs.dconf.enable = true;

      services.xserver.xkb = {
        layout = "us";
        variant = "dvorak";
      };
      fonts.packages = [
        pkgs.noto-fonts
        pkgs.noto-fonts-color-emoji
        pkgs.nerd-fonts.fira-code
      ];
      console = {
        keyMap = "dvorak";
        earlySetup = true;
        colors = [
          "222222"
          "D81765"
          "6FD01A"
          "F6B841"
          "16B1FB"
          "D783FF"
          "76D6FF"
          "EBEBEB"
          "666666"
          "F2163E"
          "80CC33"
          "FFB000"
          "289CD5"
          "F736C4"
          "00D4D4"
          "F8F8F8"
        ];
      };

      hardware.graphics = {
        enable = true;
        enable32Bit = true;
      };
      hardware.enableRedistributableFirmware = true;
      boot = {
        supportedFilesystems = [ "zfs" ];
        kernelParams = [
          "zfs.zfs_arc_max=2147483648" # 2 GiB ARC (RAM Cache) cap.
          # For Plymouth
          "quiet"
          "splash"
        ];
        loader = {
          timeout = 1;
          limine = {
            enable = true;
            maxGenerations = 10;
            extraEntries = ''
              /Windows
                protocol: efi
                path: uuid(e0f8337a-8709-4673-a27d-c5acc8c7f3d8):/EFI/Microsoft/Boot/bootmgfw.efi
            '';
          };
          efi.canTouchEfiVariables = true;
        };
        initrd.kernelModules = [ "amdgpu" ];
        plymouth = {
          enable = true;
          theme = "hexagon_2";
          themePackages = [
            pkgs.adi1090x-plymouth-themes
          ];
        };
      };
      services.greetd = {
        enable = true;
        # Automatically start Niri for the main user
        settings.initial_session = {
          command = "niri-session";
          user = username;
        };
        # Fallback to tuigreet in case the initial session ends.
        settings.default_session = {
          command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --cmd niri-session";
          user = "greeter";
        };
      };
      services.openssh.enable = true;

      services.syncthing = {
        enable = true;
        # Makes sure the files managed by syncthing belong to my user account.
        user = username;
        group = "users";
        dataDir = "${base-home-dir}/${username}/syncthing";
        configDir = "${userConfigDir}/syncthing";
        openDefaultPorts = true;
        settings.gui.insecureSkipHostcheck = true; # For reverse proxy support.
        # Allow stateful management of devices and shared folders without NixOS overwriting
        # the config on rebuild.
        overrideDevices = false;
        overrideFolders = false;
        # Synchronize pulumi filesystem state between gathering-hub and yukomo.
        settings = {
          devices."MBP-Robin" = {
            id = "MABD5SD-PZT6Z72-U45H24C-DMMSBDS-EQ3A7FH-TYAHQ5M-UVMAQ4R-BUTC3QV";
          };
          folders."pulumi-state" = {
            id = "pulumi-state";
            label = "Pulumi State (.dotfiles)";
            path = "${userConfigDir}/home-manager/pulumi/state";
            devices = [ "MBP-Robin" ];
          };
        };
      };

      networking = {
        hostId = "1fbbe0b5"; # Randomly generated during install
        hostName = hostname;
        useDHCP = lib.mkDefault true;
        networkmanager.enable = true;
        firewall = {
          enable = true;
          checkReversePath = "loose";
        };
        wg-quick.interfaces.AsteraGate = {
          configFile = "/etc/wireguard/AsteraGate.conf"; # Manually exported from Unifi and placed here.
          autostart = true; # set false if this machine also visits your apartment LAN
        };
      };
      # Wait for DNS at boot since endpoint uses DDNS (gate.furahiya.nexus)
      systemd.services.wg-quick-AsteraGate = {
        after = [
          "network-online.target"
          "nss-lookup.target"
        ];
        wants = [
          "network-online.target"
          "nss-lookup.target"
        ];
      };

      nix = {
        settings = {
          experimental-features = [
            "nix-command"
            "flakes"
          ];
          trusted-users = [ username ];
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
        };
      };
      environment.systemPackages = with pkgs; [
        git
        helix
        lsd
        bat
        zsh
        tmux
        noctalia
        xwayland-satellite
        alacritty
        wl-clipboard
        fuzzel
        swaylock
        wireguard-tools
        stremio-linux-shell
        obsidian
      ];
      environment.sessionVariables = {
        NIXOS_OZONE_WL = "1"; # Relevant for Electron/Chromium apps
        # So I can refer to this from the .Void project.
        OBSIDIAN_PERSONAL_VAULT = "${base-home-dir}/${username}/Obsidian/personal-vault";
      };

      nixpkgs.pkgs = pkgs;
      programs = {
        zsh.enable = true;
      };

      users.users = {
        # untio11
        "${username}" = {
          isNormalUser = true;
          # TODO: password via sops
          # hashedPasswordFile = config.sops.secrets."untio11_gathering_hub_password_hash".path;
          initialPassword = "temp";
          description = "Robin Kneepkens";
          extraGroups = [
            "networkmanager"
            "wheel"
            "users"
          ];
          home = "${base-home-dir}/${username}";
          shell = pkgs.zsh;
        };
      };

      # Locale/internationalisation properties.
      time.timeZone = "Europe/Amsterdam";
      i18n.defaultLocale = "en_US.UTF-8";

      # Because of Windows dual-boot.
      time.hardwareClockInLocalTime = true;

      zramSwap.enable = true; # Create virtual swap drive in RAM with compression.
      services.zfs.autoScrub.enable = true;
      fileSystems."/persist".neededForBoot = true;

      preservation = {
        enable = true;
        preserveAt."/persist" = {
          directories = [
            "/var/lib/nixos"
            "/var/log"
            "/etc/NetworkManager/system-connections"
            "/etc/wireguard"
            "/var/lib/bluetooth"
            "/home"
            "/etc/ssh"
          ];
          files = [
            {
              file = "/etc/machine-id";
              inInitrd = true;
            }
          ];
        };
      };

      # Preservation/Impermanence: wipe before boot.
      boot.initrd.systemd.services.rollback = {
        description = "Rollback ZFS root dataset to blank snapshot";
        wantedBy = [ "initrd.target" ];
        after = [ "zfs-import-zroot.service" ];
        before = [ "sysroot.mount" ];
        path = [ pkgs.zfs ];
        unitConfig.DefaultDependencies = "no";
        serviceConfig.Type = "oneshot";
        script = "zfs rollback -r zroot/local/root@blank";
      };

      # Disable this service, because it fails during nixos-rebuild-switch.
      # It mistakenly tries to write to /etc/machine-id because it's mounted.
      systemd.suppressedSystemUnits = [ "systemd-machine-id-commit.service" ];

      # Disable so I don't get lectured after every reboot.
      security.sudo.extraConfig = "Defaults lecture = never";

      system.stateVersion = "26.11"; # Did you read the comment?
    };
}
