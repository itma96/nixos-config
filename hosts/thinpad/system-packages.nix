# hosts/thinpad/system-packages.nix - Extra system packages.
# Base packages and fonts come from modules/common.nix; 
# this file only adds what's unique to this machine.
{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    gparted
  ];
}
