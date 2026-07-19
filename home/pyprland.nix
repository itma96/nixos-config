# home/pyprland.nix - pyprland companion daemon for Hyprland.
# Currently used only for the "scratchpads" plugin: monitor-aware toggleable
# windows. Size/position are percentages of the *focused* monitor, so the
# notes scratchpad lands correctly on any monitor/resolution -- unlike a
# static Hyprland windowrule, which is evaluated once at window spawn against
# the monitor it opened on.
{ pkgs, ... }:

{
  home.packages = [ pkgs.pyprland ];

  # pyprland reads ~/.config/hypr/pyprland.toml. The daemon (pypr) is started
  # from Hyprland's exec-once (home/hyprland.nix); SUPER+N runs "pypr toggle
  # notes" there as well.
  xdg.configFile."hypr/pyprland.toml".text = ''
    [pyprland]
    plugins = ["scratchpads"]

    # Yellow sticky-note terminal (kitty theme from home/kitty.nix).
    # lazy = true spawns it on first toggle instead of at login.
    [scratchpads.notes]
    command = "kitty --title kitty-notes --class kitty-notes --config ~/.config/kitty/yellow-notes.conf -e nano ~/notes.txt"
    class = "kitty-notes"
    size = "30% 50%"
    position = "70% 0%"
    lazy = true
  '';
}
