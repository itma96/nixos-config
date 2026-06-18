# configuration.nix - Lenovo ThinkPad X230
{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/common.nix
  ];

  # --- Bootloader: GRUB in legacy/BIOS mode ---
  boot.loader.grub = {
    enable = true;
    device = "/dev/sda";
    useOSProber = false;
  };

  # --- Graphics: Intel HD 4000 (Ivy Bridge) ---
  # i915 auto-loads; add VAAPI for hardware video decode.
  hardware.graphics.extraPackages = with pkgs; [
    intel-vaapi-driver     # i965 driver, needed for Ivy Bridge
    libvdpau-va-gl
  ];
  environment.variables.LIBVA_DRIVER_NAME = "i965";

  # --- Host capability profile (overrides modules/defaults.nix) ---
  # gpu defaults to "intel" and gaming to false, which already suit this
  # laptop; only the keyboard layout differs from the defaults.
  host = {
    gpu = "intel";
    keyboardLayout = "gb";   # drives X/XWayland, the SDDM greeter, and Hyprland
  };

  # --- Locale / keyboard (preserved from the fresh install) ---
  # X/XWayland xkb layout is derived from host.keyboardLayout in common.nix;
  # only the TTY console keymap (different naming) is set explicitly here.
  time.timeZone = "Europe/Bucharest";
  i18n.defaultLocale = "en_US.UTF-8";
  console.keyMap = "uk";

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
