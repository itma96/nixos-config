# system-packages.nix - Extra system packages.
# Podman, fonts and the lean base packages come from modules/common.nix; this
# file only adds what's unique to this machine (NAS clients, printing helpers).
{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    
  ];
}
