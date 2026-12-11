{
  config,
  pkgs,
  inputs,
  profile,
  ...
}:
let
  # Note: the `xdg.*Home` properties use `home.homeDirectory` as a base.
  hm = "${config.xdg.configHome}/home-manager";
in
{
  home = {
    username = profile.username;
    homeDirectory = with profile; "${base-home-dir}/${username}";
    sessionVariables = {
      HM_HOME = hm;
    };
    shellAliases = {
      home = "cd ${hm}";
    };
    packages = with pkgs; [
      # Personal packages
      nerd-fonts.jetbrains-mono
      nerd-fonts.fira-code
      nerd-fonts.dejavu-sans-mono
      bat
      fzf
      fd # Replacement for find
      cowsay
      fastfetch
      ov # No nice home manager module with options, so config file manually placed by ./programs/ov.nix
      nix
      nixd
      nixfmt # Nix code formatter
      nixfmt-tree # `treefmt <root>` For running nixfmt recursively on directories
      poppler-utils # PDF tools such as pdftotext and pdfinfo
      gh
      sops
      age
      ripgrep
    ];
    stateVersion = "23.05";
  };

  imports = [
    # Include the profile specific config. Introduces `config.profile` with some extra properties.
    profile.cfg
    # Enable nix-colors.
    inputs.nix-colors.homeManagerModule
    # Import programs with their configuration
    ./programs/lsd.nix
    ./programs/git.nix
    ./programs/jujutsu.nix
    ./programs/alacritty.nix
    ./programs/tmux.nix
    ./programs/direnv.nix
    ./programs/helix.nix
    ./programs/zsh/zsh.nix
    ./programs/ov.nix
    ./util/hswitch.nix
    # ./programs/ghostty.nix # Broken on macOS
  ];

  # Expose the `nix-colors` color scheme under `config.colorScheme`.
  colorScheme = import ./global/colorschemes/default-terminal.nix;
  # Enable Home Manager to install user fonts. Added in `home.packages`.
  fonts.fontconfig.enable = true;
  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
