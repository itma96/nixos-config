# modules/snap.nix - Snap package manager support.
#
# Enables snapd and the apparmor service required for snap confinement.
# Note: On NixOS, some snaps may have reduced functionality due to hardcoded
# paths. Classic-mode snaps work better than strictly confined ones.
{ config, lib, pkgs, ... }:

{
  options.snap = {
    enable = lib.mkEnableOption "Snap package manager (snapd)";
  };

  config = lib.mkIf config.snap.enable {
    # Snapd requires apparmor for confinement.
    services.snap.enable = true;

    # Ensure the snap bin directory is in PATH for all users.
    environment.systemPackages = [ pkgs.snapd ];

    # Add snap bin directories to PATH.
    environment.sessionVariables = {
      PATH = [ "/var/lib/snapd/snap/bin" ];
    };
  };
}
