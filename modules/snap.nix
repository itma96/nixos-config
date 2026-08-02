# modules/snap.nix - Snap package manager support.
#
# Enables snapd via nix-snapd (github:nix-community/nix-snapd).
# Note: On NixOS, some snaps may have reduced functionality due to hardcoded
# paths. Classic-mode snaps work better than strictly confined ones.
#
# The nix-snapd module is imported in flake.nix; this module just provides
# a local option to enable/disable it.
{ config, lib, ... }:

{
  options.snap = {
    enable = lib.mkEnableOption "Snap package manager (snapd)";
  };

  config = lib.mkIf config.snap.enable {
    # Enable snapd via nix-snapd module (imported in flake.nix).
    services.snap.enable = true;
  };
}
