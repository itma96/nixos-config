{ ... }:

{
  programs.kitty = {
    enable = true;
    font = {
      name = "JetBrainsMono Nerd Font";
      size = 12;
    };
    settings = {
      background_opacity = "0.85";
    };
  };

  # Enable Catppuccin theming for Kitty
  catppuccin.kitty.enable = true;

  # Yellow notes config for scratchpad
  xdg.configFile."kitty/yellow-notes.conf".text = ''
    background          #fff8b3
    foreground          #2b1e00
    background_opacity  0.95
    font_family         JetBrainsMono Nerd Font
    font_size           13
  '';
}