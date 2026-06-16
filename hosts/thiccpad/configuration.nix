# hosts/thiccpad/configuration.nix - Lenovo ThinkPad X230
# coreboot + SeaBIOS payload => legacy/BIOS boot => GRUB on the disk MBR.
{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/common.nix
  ];

  # --- Bootloader: GRUB in legacy/BIOS mode ---
  # SeaBIOS loads the bootloader from the disk's MBR, so GRUB installs to the
  # whole disk (confirmed /dev/sda from lsblk; root is sda1, swap sda2).
  boot.loader.grub = {
    enable = true;
    device = "/dev/sda";
    useOSProber = false;   # single-OS machine
  };

  # --- Graphics: Intel HD 4000 (Ivy Bridge) ---
  # i915 auto-loads; add VAAPI for hardware video decode.
  hardware.graphics.extraPackages = with pkgs; [
    intel-vaapi-driver     # i965 driver, correct for Ivy Bridge
    libvdpau-va-gl
  ];
  environment.variables.LIBVA_DRIVER_NAME = "i965";

  # --- Locale / keyboard (preserved from the fresh install) ---
  time.timeZone = "Europe/Bucharest";
  i18n.defaultLocale = "en_US.UTF-8";
  console.keyMap = "uk";
  services.xserver.xkb = {
    layout = "gb";
    variant = "";
  };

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
