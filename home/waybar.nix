# home/waybar.nix
{ pkgs-unstable, ... }:
{
  programs.waybar = {
    enable = true;
    package = pkgs-unstable.waybar;
    settings = {
      mainBar = {
        layer = "top";
        position = "top";
        height = 36;
        spacing = 4;
        reload_style_on_change = true;
        modules-left = [ "hyprland/workspaces" "mpris" ];
        modules-center = [ "hyprland/window" ];
        modules-right = [ "backlight" "pulseaudio" "cpu" "memory" "temperature" "network" "custom/network-menu" "tray" "battery" "custom/keyboard-layout" "clock" "custom/power" ];

        "hyprland/workspaces" = {
          "format" = "{id}";
          "on-click" = "activate";
          "format-icons" = {
            "default" = "";
            "active" = "";
            "urgent" = "";
          };
          "sort-by-number" = true;
        };
        
        "hyprland/window" = {
          "format" = "{}";
          "separate-outputs" = true;
          "max-length" = 50;
        };

        "mpris" = {
          "format" = "󰎆 {title} — {artist}";
          "format-paused" = "󰏤 {title} — {artist}";
          "format-stopped" = "";          # hide when nothing is loaded
          "max-length" = 40;
          "on-click" = "playerctl play-pause";   # click to toggle play/pause
          "on-scroll-up" = "playerctl next";
          "on-scroll-down" = "playerctl previous";
          "tooltip-format" = "{player}: {title} - {artist}";
        };

        "pulseaudio" = {
          "format" = "{icon} {volume}%";
          "format-muted" = "󰖁 Muted";
          "format-icons" = {
            "default" = [ "󰕿" "󰖀" "󰕾" ];
          };
          "on-click" = "pwvucontrol";
        };

        "backlight" = {
          "format" = "{icon} {percent}%";
          "format-icons" = [ "󰃞" "󰃟" "󰃠" ];
          "on-scroll-up" = "brightnessctl set +5%";
          "on-scroll-down" = "brightnessctl set 5%-";
          "tooltip" = false;
        };

        "network" = {
          "format-wifi" = "󰖩 {signalStrength}%";
          "format-ethernet" = "󰈀";
          "format-disconnected" = "󰌙";
          "tooltip-format" = "{ifname}: {essid} via {gwaddr}";
        };

        "custom/network-menu" = {
          "format" = "󰛳";
          "tooltip" = false;
          # A second click closes the menu; flock stops quick clicks stacking it.
          "on-click" = "pkill -f '[-]p Networks' || flock -n -o \"$XDG_RUNTIME_DIR/network-menu.lock\" networkmanager_dmenu";
        };

        "cpu" = {
          "format" = "󰍛 {usage}%";
          "interval" = 5;
          "tooltip" = true;
          "on-click" = "kitty -e btop";
        };

        "memory" = {
          "format" = "  {}%";
          "interval" = 10;
          "tooltip" = true;
          "on-click" = "kitty -e bash -c 'free -h; read'";
        };

        # Native temperature module (replaces the old waybar-temps script).
        # hwmon-path-abs pins the coretemp sensor by its stable platform path;
        # bare hwmonN indices shuffle between boots. `find-temp-sensors` helps
        # locate the equivalent path on other hardware.
        "temperature" = {
          "hwmon-path-abs" = "/sys/devices/platform/coretemp.0/hwmon";
          "input-filename" = "temp1_input";
          "interval" = 10;
          "critical-threshold" = 85;
          "format" = "󰔏 {temperatureC}°C";
          "format-critical" = "󰸁 {temperatureC}°C";
          "on-click" = "kitty -e bash -c 'sensors; read'";
        };

        "battery" = {
          "states" = {
            "warning" = 30;
            "critical" = 15;
          };
          "format" = "{icon} {capacity}%";
          "format-charging" = "󰂄 {capacity}%";
          "format-plugged" = "󰚥 {capacity}%";
          "format-full" = "󰁹 {capacity}%";
          "format-icons" = [ "󰂎" "󰁺" "󰁻" "󰁼" "󰁽" "󰁾" "󰁿" "󰂀" "󰂁" "󰂂" "󰁹" ];
          "tooltip-format" = "{capacity}% — {timeTo}\n{power}W";
        };

        "custom/keyboard-layout" = {
          # hyprland/language can't resolve {short} on NixOS (empty "..." label)
          # and can't show a flag, so compute the label ourselves. on-click
          # cycles the layout and signals waybar to refresh instantly; interval
          # is just a safety-net resync.
          "exec" = "kb-layout";
          "interval" = 30;
          "signal" = 8;
          "format" = "{}";
          "on-click" = "hyprctl switchxkblayout all next && pkill -RTMIN+8 waybar";
          "tooltip" = false;
        };

        "clock" = {
          "format" = "{:%I:%M %p}";
          "tooltip-format" = "<big>{:%A, %d %B %Y}</big>\n<tt><small>{calendar}</small></tt>";
          "calendar" = {
            "mode" = "year";
            "mode-mon-col" = 3;
            "weeks-pos" = "right";
            "on-scroll" = 1;
            "format" = {
              "months" = "<span color='#ffead3'><b>{}</b></span>";
              "days" = "<span color='#ecc6d9'><b>{}</b></span>";
              "weeks" = "<span color='#99ffdd'><b>W{}</b></span>";
              "weekdays" = "<span color='#ffcc66'><b>{}</b></span>";
              "today" = "<span color='#ff6699'><b><u>{}</u></b></span>";
            };
          };
        };
        
        "tray" = {
          "icon-size" = 16;
          "spacing" = 10;
          "ignore-list" = [ "nm-applet" ];  # custom/network-menu replaces it
        };

        "custom/power" = {
          "format" = "󰐥";
          "tooltip" = false;
          "on-click" = "wlogout";   # opens the graphical power menu (also SUPER+X)
        };

      };
    };
    # Clean and elegant styling with Catppuccin
    style = ''
      @import "catppuccin.css";
      
      * {
        font-family: "JetBrainsMono Nerd Font", "JetBrains Mono", "Inter", "Noto Sans", sans-serif;
        font-size: 14px;
        font-weight: 500;
        min-height: 0;
        border: none;
      }

      window#waybar {
        background-color: @base;
        color: @text;
        padding: 4px 8px;
      }

      #workspaces button {
        padding: 4px 8px;
        margin: 4px 2px;
        background: transparent;
        color: @subtext0;
      }

      #workspaces button.active {
        background: @mauve;
        color: @base;
        border-radius: 4px;
      }

      #workspaces button:hover {
        background: @surface1;
        color: @text;
        border-radius: 4px;
      }

      #cpu, #memory, #temperature, #pulseaudio,
      #network, #clock, #mpris, #custom-keyboard-layout,
      #backlight, #battery, #custom-network-menu, #custom-power {
        padding: 4px 10px;
        margin: 4px 3px;
        background: @surface0;
        color: @text;
        border-radius: 4px;
      }

      #custom-network-menu {
        padding: 4px 22px 4px 18px;
      }

      #battery.charging {
        color: @green;
      }
      #battery.warning:not(.charging) {
        color: @yellow;
      }
      #battery.critical:not(.charging) {
        background: @red;
        color: @base;
        animation: temp-warning 1s ease-in-out infinite alternate;
      }

      #custom-power {
        color: @red;
        padding: 4px 11px 4px 9px;
      }
      #custom-power:hover {
        background: @red;
        color: @base;
      }

      #temperature.critical {
        background: @red;
        color: @base;
        animation: temp-warning 1s ease-in-out infinite alternate;
      }

      @keyframes temp-warning {
        from { opacity: 1; }
        to { opacity: 0.7; }
      }

      #window {
        background: transparent;
        color: @subtext1;
        font-style: italic;
      }

      #tray {
        padding: 4px 10px;
        margin: 4px 3px;
        background: @surface0;
        border-radius: 4px;
      }
    '';
  };

  # Enable Catppuccin theming for Waybar
  catppuccin.waybar = {
    enable = true;
    mode = "createLink";
  };
}