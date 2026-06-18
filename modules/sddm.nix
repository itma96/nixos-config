# sddm.nix - SDDM Display Manager Configuration with Catppuccin Theme
{ config, pkgs, lib, ... }:

let
  # Custom Hyprland session that uses home-manager's start-hyprland wrapper
  hyprland-session = pkgs.writeTextDir "share/wayland-sessions/hyprland.desktop" ''
    [Desktop Entry]
    Name=Hyprland
    Comment=An intelligent dynamic tiling Wayland compositor
    Exec=start-hyprland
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
          # MinimumUid alone can't catch nixbld users (uid 30001+ > MinimumUid).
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
      background = "${../wallpapers/f1-3.png}";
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
  # mainly a safety net -- it keeps the greeter's keymap correct and fixes the
  # bogus "ZZ" indicator that appears if SDDM ever falls back to its embedded
  # (Breeze) theme. Kept intentionally; harmless no-op under the themed greeter.
  systemd.services.display-manager.environment = {
    XKB_DEFAULT_LAYOUT = config.services.xserver.xkb.layout;
    XKB_DEFAULT_VARIANT = config.services.xserver.xkb.variant;
  };

  # ---------------------------------------------------------------------------
  # Runtime Directories
  # ---------------------------------------------------------------------------
  systemd.tmpfiles.rules = [
    "d /var/lib/sddm 0755 sddm sddm"
    "d /var/lib/sddm/.config 0755 sddm sddm"
    "d /var/lib/sddm/.config/hypr 0755 sddm sddm"
  ];

  # ---------------------------------------------------------------------------
  # Hyprland Greeter Session
  # ---------------------------------------------------------------------------
  environment.etc."sddm/hyprland.conf" = {
    text = ''
      # Basic Hyprland configuration for SDDM
      monitor=,preferred,auto,1

      # Use integrated GPU for SDDM to save power
      env = WLR_DRM_DEVICES,/dev/dri/card0

      # Basic appearance with Catppuccin Mocha colors
      general {
        border_size = 2
        gaps_in = 5
        gaps_out = 10
        col.active_border = rgba(cba6f7ff)    # Catppuccin Mocha mauve
        col.inactive_border = rgba(313244ff)  # Catppuccin Mocha surface0
      }

      decoration {
        rounding = 10
        blur {
          enabled = true
          size = 3
          passes = 1
        }
      }

      # Basic animations
      animations {
        enabled = yes
        bezier = myBezier, 0.05, 0.9, 0.1, 1.05
        animation = windows, 1, 3, myBezier
        animation = windowsOut, 1, 3, default, popin 80%
        animation = fade, 1, 3, default
      }
    '';
  };

  system.activationScripts.sddmConfig = ''
    if [ ! -f /var/lib/sddm/.config/hypr/hyprland.conf ]; then
      ln -sf /etc/sddm/hyprland.conf /var/lib/sddm/.config/hypr/hyprland.conf 2>/dev/null || true
    fi
  '';
}
