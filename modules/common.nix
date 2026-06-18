# modules/common.nix - Shared system + home-manager config, parametrized per host.
{ config, lib, pkgs, pkgs-unstable, theme, catppuccin, ... }:

{
  imports = [
    ./host.nix   # host.* capability options schema (gpu, gaming, keyboardLayout)
    ./user.nix   # user.* identity options schema (username, group, git identity)
    ./sddm.nix   # SDDM display manager (shared, host-agnostic)
  ];

  networking.hostName = config.host.hostname;

  # Host facts applied from the host's host.nix profile.
  time.timeZone = config.host.timezone;
  i18n.defaultLocale = config.host.locale;
  console.keyMap = config.host.consoleKeyMap;

  # Keyboard layout for X/XWayland (and, via the sddm module, the greeter).
  # Single source of truth: host.keyboardLayout. Native Wayland/Hyprland reads
  # the same value through home-manager (see home/hyprland.nix).
  services.xserver.xkb.layout = config.host.keyboardLayout;

  # Networking
  networking.networkmanager.enable = true;
  networking.networkmanager.plugins = with pkgs; [
    networkmanager-openvpn
    networkmanager-openconnect
  ];
  networking.enableIPv6 = false;        # Prevent VPN leaks
  networking.firewall.enable = true;    # Per-host ports added in host files

  services.resolved.enable = true;
  services.upower.enable = true;

  # Audio via PipeWire
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # User account (identity comes from the host's user.nix -> config.user.*)
  users.users.${config.user.username} = {
    isNormalUser = true;
    description = config.user.fullName;
    group = config.user.group;
    home = config.user.homeDirectory;
    extraGroups = [ "networkmanager" "wheel" "video" ];
    shell = pkgs.zsh;
  };

  programs.zsh.enable = true;
  programs.ssh.startAgent = false;      # Using 1Password SSH agent

  # Home Manager
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup";
    # host.* is read by home modules via osConfig (the system config), so it
    # doesn't need to be threaded through here.
    extraSpecialArgs = { inherit pkgs-unstable theme; };
    users.${config.user.username} = {
      imports = [
        catppuccin.homeModules.catppuccin
        ../home/hyprland.nix
        ../home/waybar.nix
        ../home/wofi.nix
        ../home/wlogout.nix
        ../swww/swww.nix
        ../hyprlock/hyprlock.nix
        ../home/packages.nix
        ../home/cli-tools.nix
        ../home/browsers.nix
        ../home/vscode.nix
        ../home/neovim.nix
        ../home/kitty.nix
        ../home/1password.nix
        ../home/shell.nix
        ../home/git.nix
        ../home/scripts.nix
        ../home/direnv.nix
        ../home/environment.nix
        ../home/default-apps.nix
        ../home/service.nix
        ../home/gtk.nix
      ];
      catppuccin = {
        enable = true;
        flavor = "mocha";
      };
      home.stateVersion = config.host.stateVersion;
    };
  };

  # Nix configuration
  nix.settings.trusted-users = [ "root" config.user.username ];
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.settings.download-buffer-size = 134217728;
  nix.settings.keep-outputs = true;
  nix.settings.keep-derivations = true;
  nix.settings.auto-optimise-store = true;
  nixpkgs.config.allowUnfree = true;

  nix.gc = {
    automatic = true;
    dates = "daily";
    options = "--delete-older-than 7d";   # Less aggressive than the desktop's 3d
  };
  systemd.user.services.nix-gc-user = {
    description = "Nix Garbage Collector (User)";
    script = "${pkgs.nix}/bin/nix-collect-garbage --delete-older-than 7d";
    serviceConfig = { Type = "oneshot"; User = config.user.username; };
  };
  systemd.user.timers.nix-gc-user = {
    description = "Nix Garbage Collection Timer (User)";
    wantedBy = [ "timers.target" ];
    timerConfig = { OnCalendar = "daily"; RandomizedDelaySec = "1800"; Persistent = true; };
  };

  system.autoUpgrade.enable = false;

  # Hyprland (Wayland)
  programs.hyprland.enable = true;
  programs.hyprland.xwayland.enable = true;

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.common.default = "*";
  };

  security.pam.services.hyprlock = {};
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.sddm.enableGnomeKeyring = true;

  # dconf D-Bus service must be enabled so home-manager can apply GTK/dconf
  # settings during activation (otherwise: "The name is not activatable").
  programs.dconf.enable = true;

  services.fstrim.enable = true;

  # Shared graphics enablement. Integrated-GPU video acceleration is selected
  # by host.gpu: intel gets the i965 VAAPI driver; amd works out of the box via
  # mesa; nvidia is configured in the host's own configuration.nix.
  hardware.graphics.enable = true;
  hardware.graphics.extraPackages = with pkgs;
    lib.optionals (config.host.gpu == "intel") [ intel-vaapi-driver libvdpau-va-gl ];
  environment.variables = lib.mkIf (config.host.gpu == "intel") {
    LIBVA_DRIVER_NAME = "i965";
  };

  # Lean system packages (no NAS/printing) + fonts
  environment.systemPackages = with pkgs; [
    wireguard-tools
    networkmanagerapplet
    podman
    podman-tui
    podman-compose
    brightnessctl
    git
    wget
    vim
  ];
  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
    defaultNetwork.settings.dns_enabled = true;
  };

  fonts = {
    enableDefaultPackages = true;
    fontconfig = {
      enable = true;
      antialias = true;
      hinting = { enable = true; style = "slight"; };
      subpixel = { rgba = "rgb"; lcdfilter = "default"; };
      defaultFonts = {
        monospace = [ "JetBrainsMono Nerd Font" "JetBrains Mono" ];
        sansSerif = [ "Inter" "DejaVu Sans" ];
        serif = [ "DejaVu Serif" ];
      };
    };
    packages = with pkgs; [
      inter
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-color-emoji
      source-han-sans
      source-han-serif
    ];
  };

  system.stateVersion = config.host.stateVersion;
}
