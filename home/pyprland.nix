# home/pyprland.nix - pyprland companion daemon for Hyprland.
{ pkgs, ... }:

{
  home.packages = [ pkgs.pyprland ];

  # pyprland reads ~/.config/hypr/pyprland.toml.
  xdg.configFile."hypr/pyprland.toml".text = ''
    [pyprland]
    plugins = ["scratchpads"]

    # Yellow sticky-note terminal.
    # lazy = true spawns it on first toggle instead of at login.
    [scratchpads.notes]
    command = "kitty --title kitty-notes --class kitty-notes --config ~/.config/kitty/yellow-notes.conf -e nano ~/notes.txt"
    class = "kitty-notes"
    size = "15% 20%"
    position = "70% 10%"
    lazy = true
  '';
}
