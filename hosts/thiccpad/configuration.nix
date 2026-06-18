# configuration.nix - Lenovo ThinkPad X230
{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./host.nix                    # this host's capability profile (host.*)
    ./user.nix                    # this host's user identity (user.*)
    ../../modules/common.nix
  ];

  # --- Bootloader: GRUB in legacy/BIOS mode ---
  boot.loader.grub = {
    enable = true;
    device = "/dev/sda";
    useOSProber = false;
  };

  # Graphics (Intel HD 4000 / i965 VAAPI) and locale/keyboard/timezone are all
  # driven by ./host.nix and applied in common.nix. i915 auto-loads.

  # --- Power management (ThinkPad) ---
  services.tlp = {
    enable = true;
    settings = {
      CPU_SCALING_GOVERNOR_ON_AC = "performance";
      CPU_SCALING_GOVERNOR_ON_BAT = "powersave";
      # Battery longevity: stop charging at 80%, resume below 75%.
      START_CHARGE_THRESH_BAT0 = 75;
      STOP_CHARGE_THRESH_BAT0 = 80;
    };
  };
  services.thermald.enable = true;
  powerManagement.enable = true;

  # --- Firewall: no extra ports (desktop's Minecraft ports intentionally omitted) ---
  networking.firewall.allowedTCPPorts = [ ];
  networking.firewall.allowedUDPPorts = [ ];

  # Swap is provided by the partition declared in hardware-configuration.nix
  # (sda2), so no swapfile is defined here.
}
