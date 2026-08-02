# home/pyprland.nix - pyprland companion daemon for Hyprland.
{ pkgs, ... }:

{
  home.packages = [ pkgs.pyprland ];

  # pyprland config at ~/.config/pypr/config.toml (new location since v2.x).
  xdg.configFile."pypr/config.toml".text = ''
    [pyprland]
    plugins = ["scratchpads"]

    # Yellow sticky-note terminal.
    # lazy = true spawns it on first toggle instead of at login.
    [scratchpads.notes]
    command = "kitty --title kitty-notes --class kitty-notes --config ~/.config/kitty/yellow-notes.conf -e nano ~/notes.txt"
    class = "kitty-notes"
    size = "25% 50%"
    position = "70% 10%"
    lazy = true
  '';
}
