# modules/flatpak.nix - Flatpak package manager support.
#
# Enables Flatpak with XDG portal integration. Flatpak apps integrate well
# with NixOS since they bundle their own dependencies.
{ config, lib, pkgs, ... }:

{
  options.flatpak = {
    enable = lib.mkEnableOption "Flatpak package manager";
  };

  config = lib.mkIf config.flatpak.enable {
    services.flatpak.enable = true;

    # Flatpak needs XDG portals for file access, etc.
    # The portal is already enabled in common.nix, but we ensure the GTK
    # portal is available for Flatpak apps that need it.
    xdg.portal.enable = true;
  };
}
