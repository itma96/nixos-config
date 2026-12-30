# osConfig is the NixOS system config (host.* lives in modules/host.nix).
#
# Hyprland 0.57 only reads a Lua config, so Home Manager generates
# ~/.config/hypr/hyprland.lua from the settings below: every attribute becomes
# an hl.<name>(...) call, `_args` lists become several arguments, and mkLuaInline
# is raw Lua. API reference: share/hypr/stubs/hl.meta.lua in the Hyprland package.
{ lib, pkgs, osConfig, ... }:

let
  inherit (lib.generators) mkLuaInline;
  toLua = lib.generators.toLua { };

  # A bind is { keys, label, action }: `action` is the Lua dispatcher, `label`
  # is what the Super+/ list shows for it.
  dsp = keys: label: action: { inherit keys label action; };
  exec = keys: cmd: dsp keys cmd "hl.dsp.exec_cmd(${toLua cmd})";

  # Render a bind as hl.bind(keys, dispatcher, flags).
  mkBind = flags: bind: {
    _args = [ bind.keys (mkLuaInline bind.action) ] ++ lib.optional (flags != { }) flags;
  };

  directions = [ "left" "right" "up" "down" ];
  forDirections = f: map f directions;
  # Workspaces 1-10; workspace 10 is on the 0 key.
  forWorkspaces = f: map (n: f (toString (lib.mod n 10)) (toString n)) (lib.range 1 10);

  binds =
    [
      # -- App Launchers --
      (exec "SUPER + RETURN" "kitty")
      (exec "SUPER + D" "wofi --show drun")
      (exec "SUPER + E" "thunar")
      (exec "SUPER + O" "obsidian")
      (exec "SUPER + B" "brave-dark")
      (exec "SUPER + SHIFT + B" "firefox")
      (exec "SUPER + L" "hyprlock")
      (exec "SUPER + X" "wlogout")

      # -- Screenshots --
      (exec "Print" "screenshot full")
      (exec "SHIFT + Print" "screenshot select")

      # -- Window Management --
      (dsp "SUPER + Q" "close window" "hl.dsp.window.close()")
      (dsp "SUPER + M" "exit Hyprland" "hl.dsp.exit()")
      (dsp "SUPER + F" "toggle fullscreen" "hl.dsp.window.fullscreen()")
      (dsp "SUPER + SPACE" "toggle floating" "hl.dsp.window.float()")
      (dsp "SUPER + P" "toggle pseudotiling" "hl.dsp.window.pseudo()")  # dwindle
      (dsp "SUPER + SHIFT + P" "toggle split" ''hl.dsp.layout("togglesplit")'')
    ]

    # -- Focus / Move with Arrow Keys --
    ++ forDirections (d: dsp "SUPER + ${d}" "focus ${d}" ''hl.dsp.focus({ direction = "${d}" })'')
    ++ forDirections (d: dsp "SUPER + SHIFT + ${d}" "move window ${d}" ''hl.dsp.window.move({ direction = "${d}" })'')

    ++ [
      # -- Resize Windows --
      (dsp "SUPER + CTRL + left" "resize left" "hl.dsp.window.resize({ x = -20, y = 0, relative = true })")
      (dsp "SUPER + CTRL + right" "resize right" "hl.dsp.window.resize({ x = 20, y = 0, relative = true })")
      (dsp "SUPER + CTRL + up" "resize up" "hl.dsp.window.resize({ x = 0, y = -20, relative = true })")
      (dsp "SUPER + CTRL + down" "resize down" "hl.dsp.window.resize({ x = 0, y = 20, relative = true })")

      # -- Keybinding Helper --
      (exec "SUPER + slash" "hypr-keybinds")

      # -- Clipboard Manager --
      (exec "SUPER + V" "cliphist list | wofi --dmenu | cliphist decode | wl-copy")

      # -- Notes Scratchpad  --
      (exec "SUPER + N" "pypr toggle notes")
    ]

    # -- Workspace Navigation --
    ++ forWorkspaces (key: ws: dsp "SUPER + ${key}" "workspace ${ws}" "hl.dsp.focus({ workspace = ${ws} })")
    ++ forWorkspaces (key: ws: dsp "SUPER + SHIFT + ${key}" "move window to workspace ${ws}" "hl.dsp.window.move({ workspace = ${ws} })");

  # Laptop Fn / media keys. Binaries are referenced by full store path so
  # they work regardless of session PATH (wpctl isn't installed globally).
  brightnessctl = "${pkgs.brightnessctl}/bin/brightnessctl";
  wpctl = "${pkgs.wireplumber}/bin/wpctl";
  playerctl = "${pkgs.playerctl}/bin/playerctl";

  # Repeat while held + work on the lock screen
  repeatingMediaBinds = [
    (exec "XF86MonBrightnessUp" "${brightnessctl} set 5%+")
    (exec "XF86MonBrightnessDown" "${brightnessctl} set 5%-")
    (exec "XF86AudioRaiseVolume" "${wpctl} set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+")
    (exec "XF86AudioLowerVolume" "${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 5%-")
  ];
  # Work on the lock screen
  mediaBinds = [
    (exec "XF86AudioMute" "${wpctl} set-mute @DEFAULT_AUDIO_SINK@ toggle")
    (exec "XF86AudioMicMute" "${wpctl} set-mute @DEFAULT_AUDIO_SOURCE@ toggle")
    (exec "XF86AudioPlay" "${playerctl} play-pause")
    (exec "XF86AudioPause" "${playerctl} play-pause")
    (exec "XF86AudioNext" "${playerctl} next")
    (exec "XF86AudioPrev" "${playerctl} previous")
  ];

  busctl = "${pkgs.systemd}/bin/busctl";

  autostart = [
    "waybar"
    "pypr"  # pyprland daemon
    "nm-applet --indicator"  # NetworkManager tray applet (wifi picker)
    "blueman-applet"  # Bluetooth tray applet
    "awww-daemon"  # Start awww wallpaper daemon
    "wallpaper-rotate"  # Set random wallpaper at startup
    "wl-paste --type text --watch cliphist store"  # Start clipboard history daemon
    "wl-paste --type image --watch cliphist store"  # Store image clipboard items
  ];

  # Super+/ list of the keybindings above, using Wofi's Pango markup support.
  keybinds-list = pkgs.writeText "hypr-keybinds.txt" (
    lib.concatMapStrings (b: "<b>${b.keys}</b>: ${lib.escapeXML b.label}\n") binds
  );
  keybinds-script = pkgs.writeShellScriptBin "hypr-keybinds" ''
    wofi --show dmenu --allow-markup -p "Hyprland Keybindings" < ${keybinds-list}
  '';

  # Waybar's bars never look again for a tray icon they have lost, so announce
  # the registered ones again. Twice, in case the first is too early at login.
  tray-refresh = pkgs.writeShellScript "tray-refresh" ''
    watcher="org.kde.StatusNotifierWatcher /StatusNotifierWatcher org.kde.StatusNotifierWatcher"
    for delay in 3 12; do
      sleep "$delay"
      ${busctl} --user --json=short get-property $watcher RegisteredStatusNotifierItems \
        | ${pkgs.jq}/bin/jq -r '.data[]' \
        | while read -r item; do
            ${busctl} --user call $watcher RegisterStatusNotifierItem s "$item"
          done
    done
  '';

in
{
  # Hyprland window manager configuration
  # This is the single source of truth for Hyprland version and settings
  wayland.windowManager.hyprland = {
    enable = true;
    # Inherit the system's Hyprland (modules/common.nix; stable, matching the
    # mesa/GBM stack) so the session, system install, and portal don't drift
    package = osConfig.programs.hyprland.package;
    # Set explicitly: Home Manager still defaults to the old hyprland.conf
    # format for this host's stateVersion, and Hyprland 0.57 ignores that file.
    configType = "lua";
    settings = {
      monitor = {
        output = "";
        mode = "preferred";
        position = "auto";
        scale = 1;
      };

      config = {
        # Keyboard layout/variant: native Wayland compositors ignore
        # services.xserver.xkb, so Hyprland defaults to "us" unless told
        # otherwise. Driven by the host's profile (host.keyboardLayout/Variant),
        # same source as X/greeter.
        input = {
          kb_layout = osConfig.host.keyboardLayout;
          kb_variant = osConfig.host.keyboardVariant;
        };

        # Border colors are not set, so Hyprland's defaults apply (white for
        # the active window, dark grey for the others).
        general = {
          gaps_in = 5;
          gaps_out = 10;
          border_size = 2;
        };

        decoration = {
          rounding = 10;
          blur = {
            enabled = true;
            size = 5;
            passes = 2;
          };
        };

        # Keep each split's direction. Without this, "toggle split"
        # (Super+Shift+P) has no effect.
        dwindle.preserve_split = true;

        animations.enabled = true;
      };

      # Home Manager writes curves before the animations that use them.
      curve = {
        _args = [
          "myBezier"
          {
            type = "bezier";
            points = [ [ 0.05 0.9 ] [ 0.1 1.05 ] ];
          }
        ];
      };
      animation = [
        { leaf = "windows"; enabled = true; speed = 7; bezier = "myBezier"; }
        { leaf = "windowsOut"; enabled = true; speed = 7; bezier = "default"; style = "popin 80%"; }
        { leaf = "border"; enabled = true; speed = 10; bezier = "default"; }
        { leaf = "fade"; enabled = true; speed = 7; bezier = "default"; }
        { leaf = "workspaces"; enabled = true; speed = 6; bezier = "default"; }
      ];

      # Ignore apps' requests to open maximized, so new windows tile next to the
      # existing ones instead of covering them. Super+F still toggles fullscreen.
      window_rule = [
        {
          name = "suppress-maximize-events";
          match.class = ".*";
          suppress_event = "maximize";
        }
      ];

      bind =
        map (mkBind { }) binds
        ++ map (mkBind { locked = true; repeating = true; }) repeatingMediaBinds
        ++ map (mkBind { locked = true; }) mediaBinds;
    };

    # Autostart. In extraConfig rather than settings.on because this part comes
    # after Home Manager's own start hook, which first exports the session
    # environment to systemd and D-Bus.
    extraConfig = ''
      hl.on("hyprland.start", function()
      ${lib.concatMapStringsSep "\n" (cmd: "  hl.exec_cmd(${toLua cmd})") autostart}
      end)
      for _, event in ipairs({ "hyprland.start", "monitor.added", "monitor.removed" }) do
        hl.on(event, function() hl.exec_cmd("${tray-refresh}") end)
      end
    '';
  };

  # Add our generated script to user packages
  home.packages = [ keybinds-script ];

  # The pinned catppuccin/nix module only adds color variables in the old
  # hyprland.conf format, which would break the Lua config.
  catppuccin.hyprland.enable = false;
}
