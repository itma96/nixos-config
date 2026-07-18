# sddm.nix - SDDM Display Manager Configuration with Catppuccin Theme
{ config, pkgs, ... }:

let
  # Custom Hyprland session for the greeter. Exec must be an absolute store
  # path to the *configured* Hyprland: the previous `Exec=start-hyprland`
  # exited 127 (command not found) and bounced every login back to SDDM --
  # that launcher only ships with Hyprland >= 0.53, and neither channel's
  # pinned Hyprland (stable 0.50.x / unstable 0.52.x) has it. Revisit once
  # the unstable pin reaches 0.53+.
  hyprland-session = pkgs.writeTextDir "share/wayland-sessions/hyprland.desktop" ''
    [Desktop Entry]
    Name=Hyprland
    Comment=An intelligent dynamic tiling Wayland compositor
    Exec=${config.programs.hyprland.package}/bin/Hyprland
    Type=Application
    DesktopNames=Hyprland
    Keywords=tiling;wayland;compositor;
  '';
in
{
  # ---------------------------------------------------------------------------
  # Display Manager
  # ---------------------------------------------------------------------------
  services.displayManager = {
    defaultSession = "hyprland";

    sddm = {
      enable = true;

      # Use KDE6 version for better Wayland support.
      package = pkgs.kdePackages.sddm;

      # Theme dir is named "<flavor>-<accent>"; catppuccin-sddm defaults to the
      # mauve accent, so the mocha theme installs as catppuccin-mocha-mauve.
      theme = "catppuccin-mocha-mauve";

      wayland = {
        enable = true;
        compositor = "kwin";  # Can also use weston if kwin doesn't work
      };

      settings = {
        General = {
          DisplayServer = "wayland";
          GreeterEnvironment = "QT_WAYLAND_SHELL_INTEGRATION=layer-shell";
          InputMethod = "";  # Can be set to "qtvirtualkeyboard" if needed
        };

        Theme = {
          Current = "catppuccin-mocha-mauve";
          ThemeDir = "/run/current-system/sw/share/sddm/themes";
          FacesDir = "/var/lib/AccountsService/icons";
          CursorTheme = "catppuccin-mocha-dark-cursors";
          Font = "JetBrainsMono Nerd Font";
          EnableAvatars = true;
          DisableAvatarsThreshold = 7;
        };

        Wayland = {
          CompositorCommand = "${pkgs.kdePackages.kwin}/bin/kwin_wayland --no-lockscreen --inputmethod maliit-keyboard";
          EnableHiDPI = true;
          SessionDir = "${hyprland-session}/share/wayland-sessions";
        };

        # Autologin (disabled by default, uncomment to enable)
        # Autologin = {
        #   User = "your-username";
        #   Session = "hyprland";
        # };

        Users = {
          DefaultPath = "/run/current-system/sw/bin";
          # Hide service/build accounts (nixbld1..N, daemons) from the greeter:
          # they all use the nologin shell, while real users use a login shell.
          HideShells = "/run/current-system/sw/bin/nologin";
          HideUsers = "";
          MaximumUid = 60513;
          MinimumUid = 1000;
          RememberLastSession = true;
          RememberLastUser = true;
          ReuseSession = false;
        };
      };
    };
  };

  # ---------------------------------------------------------------------------
  # Theme & Dependencies
  # ---------------------------------------------------------------------------
  environment.systemPackages = with pkgs; [
    (catppuccin-sddm.override {
      flavor = "mocha";
      fontSize = "9";
      # Nix path (not string) copies wallpaper into Nix store, readable by SDDM/root
      background = ../wallpapers/nixos-wallpaper.jpg;
      loginBackground = true;
    })
    libsForQt5.qt5.qtquickcontrols2
    libsForQt5.qt5.qtgraphicaleffects
    kdePackages.qtquick3d
    kdePackages.qtvirtualkeyboard
  ];

  # ---------------------------------------------------------------------------
  # Greeter Environment
  # ---------------------------------------------------------------------------
  # SDDM's Wayland greeter doesn't read the X11 xkb config, so feed the layout
  # via XKB_DEFAULT_* env vars on the greeter's service (derived from the
  # per-host xkb settings). See sddm/sddm#2149, sddm/sddm#1845.
  #
  # NOTE: the Catppuccin theme doesn't render a layout selector, so this is now
  # mainly a safety net -- it keeps the greeter's keymap correct if SDDM ever 
  # falls back to its embedded (Breeze) theme.
  systemd.services.display-manager.environment = {
    XKB_DEFAULT_LAYOUT = config.services.xserver.xkb.layout;
    XKB_DEFAULT_VARIANT = config.services.xserver.xkb.variant;
  };

}
