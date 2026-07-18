# osConfig is the NixOS system config (host.* lives in modules/host.nix);
# config here is home-manager's own config, used for the keybind help script.
{ pkgs, config, osConfig, ...}:

let
  # Self-referencing: access our own config to generate a help script
  keybinds = config.wayland.windowManager.hyprland.settings.bind;

  # Function to format each keybinding line for display
  format-keybind = bind:
    let
      # Split the line by comma, e.g., "SUPER, RETURN, exec, kitty"
      parts = pkgs.lib.splitString "," bind;
      # Get the keys (first 2 parts), e.g., "SUPER, RETURN"
      keys = pkgs.lib.concatStringsSep "," (pkgs.lib.take 2 parts);
      # Get the action (the rest), e.g., "exec, kitty"
      action = pkgs.lib.concatStringsSep "," (pkgs.lib.drop 2 parts);
    in
    # Format for Wofi's Pango markup support.
    "<b>${keys}</b>: ${action}";

  # Create the final list of formatted keybindings
  formatted-keybinds = pkgs.lib.map format-keybind keybinds;

  # writeShellScriptBin creates an executable script in your PATH
  keybinds-script = pkgs.writeShellScriptBin "hypr-keybinds" ''
    echo -e "${pkgs.lib.concatStringsSep "\\n" formatted-keybinds}" | wofi --show dmenu --allow-markup -p "Hyprland Keybindings"
  '';

in
{
    # Hyprland window manager configuration
    # This is the single source of truth for Hyprland version and settings
    wayland.windowManager.hyprland = {
    enable = true;
    # Inherit the system's Hyprland (pkgs-unstable, set in modules/common.nix)
    # so the session, the system install, and the portal can never skew.
    package = osConfig.programs.hyprland.package;
    # Hyprland 0.55 defaults home-manager to generating a Lua config, but HM's
    # Lua serializer is still immature. Force the hyprlang serializer instead;
    # Hyprland 0.55 still loads hyprland.conf as a fallback when no
    # hyprland.lua exists. See https://hypr.land/news/26_lua/
    configType = "hyprlang";
    settings = {
      monitor = ",preferred,auto,1";

      # Keyboard layout/variant: native Wayland compositors ignore
      # services.xserver.xkb, so Hyprland defaults to "us" unless told
      # otherwise. Driven by the host's profile (host.keyboardLayout/Variant),
      # same source as X/greeter.
      input = {
        kb_layout = osConfig.host.keyboardLayout;
        kb_variant = osConfig.host.keyboardVariant;
      };

      # Environment variables to ensure applications detect dark mode
      env = [
        "GTK_THEME,Adwaita:dark"
        "QT_STYLE_OVERRIDE,Adwaita-dark"
        "COLOR_SCHEME,prefer-dark"
        "GTK_APPLICATION_PREFER_DARK_THEME,1"
      ];

      exec-once = [
        "waybar"
        "nm-applet --indicator"  # NetworkManager tray applet (wifi picker)
        "awww-daemon"  # Start awww wallpaper daemon
        "wallpaper-rotate"  # Set random wallpaper at startup
        "wl-paste --type text --watch cliphist store"  # Start clipboard history daemon
        "wl-paste --type image --watch cliphist store"  # Store image clipboard items
        "gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'"  # Set GTK dark theme
        "gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'"  # Set color scheme preference
        "[workspace special:notes silent; float; size 400 400] kitty --title kitty-notes --class kitty-notes --config ~/.config/kitty/yellow-notes.conf -e nano ~/notes.txt"  # Notes scratchpad - kitty with nano in yellow theme
      ];

      bind = [
        # -- App Launchers --
        "SUPER, RETURN, exec, kitty"
        "SUPER, D, exec, wofi --show drun"
        "SUPER, E, exec, thunar"
        "SUPER, O, exec, obsidian"
        "SUPER, B, exec, brave-dark"
        "SUPER SHIFT, B, exec, firefox"
        "SUPER, L, exec, hyprlock"
        "SUPER, R, exec, cider"
        "SUPER, X, exec, wlogout" 

        # -- Screenshots --
        ", Print, exec, screenshot full"
        "SHIFT, Print, exec, screenshot select"

        # -- Window Management --
        "SUPER, Q, killactive,"
        "SUPER, M, exit,"
        "SUPER, F, fullscreen,"
        "SUPER, SPACE, togglefloating,"
        "SUPER, P, pseudo, # dwindle"
        "SUPER SHIFT, P, layoutmsg, togglesplit"

        # -- Focus / Move with Arrow Keys --
        "SUPER, left, movefocus, l"
        "SUPER, right, movefocus, r"
        "SUPER, up, movefocus, u"
        "SUPER, down, movefocus, d"

        "SUPER SHIFT, left, movewindow, l"
        "SUPER SHIFT, right, movewindow, r"
        "SUPER SHIFT, up, movewindow, u"
        "SUPER SHIFT, down, movewindow, d"

        # -- Resize Windows --
        "SUPER CTRL, left, resizeactive, -20 0"
        "SUPER CTRL, right, resizeactive, 20 0"
        "SUPER CTRL, up, resizeactive, 0 -20"
        "SUPER CTRL, down, resizeactive, 0 20"

        # -- Keybinding Helper --
        "SUPER, slash, exec, hypr-keybinds"

        # -- Clipboard Manager --
        "SUPER, V, exec, cliphist list | wofi --dmenu | cliphist decode | wl-copy"

        # -- Notes Scratchpad --
        "SUPER, N, togglespecialworkspace, notes"

        # -- Workspace Navigation --
        "SUPER, 1, workspace, 1"
        "SUPER, 2, workspace, 2"
        "SUPER, 3, workspace, 3"
        "SUPER, 4, workspace, 4"
        "SUPER, 5, workspace, 5"
        "SUPER, 6, workspace, 6"
        "SUPER, 7, workspace, 7"
        "SUPER, 8, workspace, 8"
        "SUPER, 9, workspace, 9"
        "SUPER, 0, workspace, 10"
        "SUPER SHIFT, 1, movetoworkspace, 1"
        "SUPER SHIFT, 2, movetoworkspace, 2"
        "SUPER SHIFT, 3, movetoworkspace, 3"
        "SUPER SHIFT, 4, movetoworkspace, 4"
        "SUPER SHIFT, 5, movetoworkspace, 5"
        "SUPER SHIFT, 6, movetoworkspace, 6"
        "SUPER SHIFT, 7, movetoworkspace, 7"
        "SUPER SHIFT, 8, movetoworkspace, 8"
        "SUPER SHIFT, 9, movetoworkspace, 9"
        "SUPER SHIFT, 0, movetoworkspace, 10"
      ];

      # Laptop Fn / media keys. Binaries are referenced by full store path so
      # they work regardless of session PATH (wpctl isn't installed globally).
      #   bindel = repeat while held + works on the lock screen
      #   bindl  = works on the lock screen
      bindel = [
        ", XF86MonBrightnessUp,   exec, ${pkgs.brightnessctl}/bin/brightnessctl set 5%+"
        ", XF86MonBrightnessDown, exec, ${pkgs.brightnessctl}/bin/brightnessctl set 5%-"
        ", XF86AudioRaiseVolume,  exec, ${pkgs.wireplumber}/bin/wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+"
        ", XF86AudioLowerVolume,  exec, ${pkgs.wireplumber}/bin/wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"
      ];
      bindl = [
        ", XF86AudioMute,    exec, ${pkgs.wireplumber}/bin/wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
        ", XF86AudioMicMute, exec, ${pkgs.wireplumber}/bin/wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"
        ", XF86AudioPlay,    exec, ${pkgs.playerctl}/bin/playerctl play-pause"
        ", XF86AudioPause,   exec, ${pkgs.playerctl}/bin/playerctl play-pause"
        ", XF86AudioNext,    exec, ${pkgs.playerctl}/bin/playerctl next"
        ", XF86AudioPrev,    exec, ${pkgs.playerctl}/bin/playerctl previous"
      ];

      general = {
        gaps_in = 5;
        gaps_out = 10;
        border_size = 2;
        allow_tearing = true; # Reduces input lag for gaming
        # Border colors will be set by Catppuccin theme
      };

      decoration = { 
        rounding = 10;
        blur = {
          enabled = true;
          size = 5;
          passes = 2;
        };
      };

      animations = {
        enabled = true; 
        bezier = "myBezier, 0.05, 0.9, 0.1, 1.05";
        animation = [
          "windows, 1, 7, myBezier"
          "windowsOut, 1, 7, default, popin 80%"
          "border, 1, 10, default"
          "fade, 1, 7, default"
          "workspaces, 1, 6, default"
        ];
      };

      # Window rules - automatically assign applications to specific workspaces.
      windowrule = [
        "match:class ^(kitty-notes)$, move (monitor_w-window_w) 0"
      ];
    };
  };

  # Add our generated script to user packages
  home.packages = [ keybinds-script ];

  # Enable Catppuccin theming for Hyprland
  catppuccin.hyprland.enable = true;
}
