{ lib, pkgs, ... }:

let
  # Cancelling the password box must not connect with an empty password, and
  # pinentry escapes some characters in what it returns.
  networkmanager-dmenu = pkgs.networkmanager_dmenu.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace networkmanager_dmenu \
        --replace-fail 'set_new_connection(nm_ap, password, adapter)' \
          'if sec == "--" or password: set_new_connection(nm_ap, password, adapter)' \
        --replace-fail 'pin = res[0].split("D ")[1]' \
          'pin = __import__("urllib.parse").parse.unquote(res[0][2:])'
    '';
  });
in
{
  # Network menu, opened from Waybar's network button.
  home.packages = [ networkmanager-dmenu ];
  xdg.configFile."networkmanager-dmenu/config.ini".text = lib.generators.toINI { } {
    dmenu = {
      dmenu_command = "wofi --insensitive --lines 12 --define single_click=true";
      active_chars = "✓";
      # A real password window, with a title and OK/Cancel.
      pinentry = "${pkgs.pinentry-qt}/bin/pinentry-qt";
    };
    editor.terminal = "kitty";
  };

  programs.wofi = {
    enable = true;
    # Minimal custom styling - using official Catppuccin Mocha colors
    style = ''
      window {
        background-color: transparent;
        border: 2px solid #cba6f7; /* Catppuccin Mocha mauve */
        border-radius: 10px;
        font-family: "JetBrainsMono Nerd Font";
      }

      #input {
        background-color: #313244; /* Catppuccin Mocha surface0 */
        color: #cdd6f4; /* Catppuccin Mocha text */
        border: none;
        border-radius: 0px;
        margin: 5px;
        padding: 5px;
      }

      #inner-box {
        color: #cdd6f4; /* Catppuccin Mocha text */
        background-color: #1e1e2e; /* Catppuccin Mocha base */
        margin: 5px;
        border-radius: 5px;
      }

      #outer-box {
        margin: 0px;
        background-color: #1e1e2e; /* Catppuccin Mocha base */
        border-radius: 10px;
      }

      #scroll {
        background-color: #1e1e2e; /* Catppuccin Mocha base */
        margin: 5px;
        padding: 5px;
      }

      #entry {
        color: #cdd6f4; /* Catppuccin Mocha text */
        background-color: #313244; /* Catppuccin Mocha surface0 */
        padding: 10px;
      }

      #entry:selected {
        background-color: #cba6f7; /* Catppuccin Mocha mauve */
        color: #1e1e2e; /* Catppuccin Mocha base */
      }
    '';
    settings = {
      show = "drun"; # Application launcher mode
      width = "40%";
      lines = 5;
      prompt = "Launch:";
      layer = "overlay"; # Appears above other windows
    };
  };
}