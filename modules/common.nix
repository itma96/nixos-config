# modules/common.nix - Shared system + home-manager config, parametrized per host.
{ inputs, config, lib, pkgs, pkgs-unstable, theme, catppuccin, ... }:

let
  # Auto-discover host-specific modules from hosts/<hostname>/home/.
  # Any .nix file dropped there is automatically imported.
  hostModulesDir = ../hosts/${config.host.hostname}/home;
  hostModules =
    if builtins.pathExists hostModulesDir
    then
      let modules = builtins.readDir hostModulesDir;
      in map (name: hostModulesDir + "/${name}") (builtins.attrNames modules)
    else [];
in
{
  # ---------------------------------------------------------------------------
  # Modules
  # ---------------------------------------------------------------------------
  imports = [
    ./host.nix     # host.* options (keyboardLayout, locales, profiles)
    ./user.nix     # user.* identity options (username, group, git identity)
    ./sddm.nix     # SDDM display manager (shared, host-agnostic)
    ./snap.nix     # Snap package manager
    ./flatpak.nix  # Flatpak package manager
  ];

  # Enable Snap and Flatpak for all hosts by default.
  snap.enable = true;
  flatpak.enable = true;

  # ---------------------------------------------------------------------------
  # Host Facts
  # ---------------------------------------------------------------------------
  # Host facts applied from the host's host.nix profile.
  networking.hostName = config.host.hostname;
  time.timeZone = config.host.timezone;
  i18n.defaultLocale = config.host.locale;
  console.keyMap = config.host.consoleKeyMap;

  # Keyboard layout/variant for X/XWayland (and, via the sddm module, the
  # greeter). Single source of truth: host.keyboardLayout/keyboardVariant.
  # Native Wayland/Hyprland reads the same values through home-manager
  # (see home/hyprland.nix).
  services.xserver.xkb.layout = config.host.keyboardLayout;
  services.xserver.xkb.variant = config.host.keyboardVariant;

  # ---------------------------------------------------------------------------
  # Nixpkgs & Nix
  # ---------------------------------------------------------------------------
  nixpkgs.config.allowUnfree = true;

  nix = {
    settings = {
      trusted-users = [ "root" config.user.username ];
      experimental-features = [ "nix-command" "flakes" ];
      download-buffer-size = 134217728;
      keep-outputs = true;
      keep-derivations = true;
      auto-optimise-store = true;
    };

    gc = {
      automatic = true;
      dates = "daily";
      options = "--delete-older-than 7d";
    };
  };

  systemd.user = {
    services.nix-gc-user = {
      description = "Nix Garbage Collector (User)";
      script = "${pkgs.nix}/bin/nix-collect-garbage --delete-older-than 7d";
      serviceConfig = {
        Type = "oneshot";
        User = config.user.username;
      };
    };

    timers.nix-gc-user = {
      description = "Nix Garbage Collection Timer (User)";
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "daily";
        RandomizedDelaySec = "1800";
        Persistent = true;
      };
    };
  };

  system.autoUpgrade.enable = false;

  # ---------------------------------------------------------------------------
  # Users & Shells
  # ---------------------------------------------------------------------------
  # User account (identity comes from the host's user.nix -> config.user.*)
  users.users.${config.user.username} = {
    isNormalUser = true;
    description = config.user.fullName;
    group = config.user.group;
    home = config.user.homeDirectory;
    extraGroups = [ "networkmanager" "wheel" "video" "incus-admin" ];
    shell = pkgs.zsh;
  };

  programs.zsh.enable = true;
  programs.ssh.startAgent = false;      # Using 1Password SSH agent

  # ---------------------------------------------------------------------------
  # Networking
  # ---------------------------------------------------------------------------
  networking.networkmanager = {
    enable = true;
    plugins = with pkgs; [
      networkmanager-openvpn
      networkmanager-openconnect
    ];
  };
  networking.enableIPv6 = false;
  networking.nftables.enable = true;    # Required for Incus
  networking.firewall.enable = true;    # Per-host ports added in host files

  services.resolved.enable = true;

  # ---------------------------------------------------------------------------
  # Desktop Session & Portals
  # ---------------------------------------------------------------------------
  # Hyprland (Wayland)
  # Compositor, portal, and mesa/GBM must all come from the SAME nixpkgs
  # channel. hardware.graphics populates /run/opengl-driver from stable, so
  # the compositor must be stable too: an unstable Hyprland links unstable
  # libgbm, can't load the stable DRI drivers, and aborts at login with
  # "Cannot create a GBM Allocator". Home-manager inherits this package via
  # osConfig (home/hyprland.nix), so the whole stack moves together -- if you
  # ever want unstable Hyprland, move hardware.graphics to unstable as well.
  programs.hyprland = {
    enable = true;
    xwayland.enable = true;
  };

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.common = {
      default = [ "hyprland" "gtk" ];
      # The Settings interface provides system preferences (color-scheme, fonts,
      # accent-color) to apps via D-Bus. Hyprland's portal doesn't implement it
      # (it focuses on Wayland-specific things like screencasts), so we route
      # Settings requests to the GTK portal which reads from dconf.
      "org.freedesktop.impl.portal.Settings" = [ "gtk" ];
    };
  };

  security.pam.services.hyprlock = {};
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.sddm.enableGnomeKeyring = true;

  # dconf D-Bus service must be enabled so home-manager can apply GTK/dconf
  # settings during activation.
  programs.dconf.enable = true;

  # ---------------------------------------------------------------------------
  # Bluetooth
  # ---------------------------------------------------------------------------
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };
  services.blueman.enable = true;  # GUI for managing Bluetooth devices

  # ---------------------------------------------------------------------------
  # Audio, Power & Storage
  # ---------------------------------------------------------------------------
  services.upower.enable = true;

  # Audio via PipeWire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  services.fstrim.enable = true;

  # Install brightnessctl's udev rules so users in the "video" group can set
  # backlight brightness without root (used by waybar's backlight module).
  services.udev.packages = [ pkgs.brightnessctl ];

  # ---------------------------------------------------------------------------
  # Graphics
  # ---------------------------------------------------------------------------
  # Shared graphics enablement. Integrated-GPU video acceleration is selected
  # by host.gpu: intel gets the i965 VAAPI driver; amd works out of the box via
  # mesa; nvidia is configured in the host's own configuration.nix (See readme).
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs;
      lib.optionals (config.host.gpu == "intel") [ intel-vaapi-driver libvdpau-va-gl ];
  };
  environment.variables = lib.mkIf (config.host.gpu == "intel") {
    LIBVA_DRIVER_NAME = "i965";
  };

  # ---------------------------------------------------------------------------
  # Dynamic Linking (nix-ld)
  # ---------------------------------------------------------------------------
  # Enable nix-ld to run unpatched dynamically linked binaries (e.g., VSCode
  # extensions that ship native binaries for generic Linux).
  # This provides a stub /lib/ld-linux-x86-64.so.2 that redirects to Nix store.
  programs.nix-ld = {
    enable = true;
    # Common libraries needed by most dynamically linked binaries.
    # Add more here if specific binaries fail with missing .so errors.
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      zlib
      openssl
      curl
      icu
    ];
  };

  # ---------------------------------------------------------------------------
  # Virtualisation
  # ---------------------------------------------------------------------------
  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
    defaultNetwork.settings.dns_enabled = true;
  };

  virtualisation.incus = {
    enable = true;
  };

  # ---------------------------------------------------------------------------
  # System Packages
  # ---------------------------------------------------------------------------
  environment.systemPackages = with pkgs; [
    git
    vim
    wget
    brightnessctl
    networkmanagerapplet
    wireguard-tools
    podman
    podman-compose
    podman-tui
  ];

  # ---------------------------------------------------------------------------
  # Fonts
  # ---------------------------------------------------------------------------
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

  # ---------------------------------------------------------------------------
  # Home Manager
  # ---------------------------------------------------------------------------
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup";
    # host.* is read by home modules via osConfig (the system config), so it
    # doesn't need to be threaded through extraSpecialArgs.
    extraSpecialArgs = { inherit inputs pkgs pkgs-unstable theme; };
    users.${config.user.username} = {
      imports = [
        catppuccin.homeModules.catppuccin

        # Base home state.
        ../home/environment.nix
        ../home/packages.nix
        ../home/default-apps.nix

        # Desktop shell.
        ../home/hyprland.nix
        ../home/pyprland.nix
        ../home/waybar.nix
        ../home/wofi.nix
        ../home/wlogout.nix
        ../home/hyprlock.nix
        ../home/service.nix
        ../home/theme.nix

        # Applications.
        ../home/browsers.nix
        ../home/kitty.nix
        ../home/vscode.nix
        ../home/neovim.nix
        ../home/1password.nix
        ../home/bitwarden.nix

        # Shell, Git, and user scripts.
        ../home/shell.nix
        ../home/git.nix
        ../home/scripts.nix
        ../home/direnv.nix
      ]
      
      # Host-specific modules
      ++ hostModules;

      catppuccin = {
        enable = true;
        flavor = "mocha";
        delta.enable = false;
        # Not used here, and the theme module still sets an input-method option
        # that Home Manager 26.11 removed.
        fcitx5.enable = false;
      };
      programs.delta.enable = true;  # Git diff viewer with catppuccin theme
      home.stateVersion = config.host.stateVersion;
    };
  };

  # ---------------------------------------------------------------------------
  # State Version
  # ---------------------------------------------------------------------------
  system.stateVersion = config.host.stateVersion;
}
