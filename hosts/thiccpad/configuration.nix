# configuration.nix - Lenovo ThinkPad X230
{ config, ... }:

{
  imports = [
    ./hardware-configuration.nix # Auto-generated hardware config
    ./host.nix                   # host's options (host.*)
    ./user.nix                   # host's user identity (user.*)
    ./system-packages.nix        # extra packages
    ../../modules/common.nix     # shared system + home-manager base
  ];  

  # --- Bootloader: GRUB in legacy/BIOS mode ---
  boot.loader.grub = {
    enable = true;
    device = "/dev/sda";
    useOSProber = false;
  };

  # --- Power management ---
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

  # Swap is provided by the partition declared in hardware-configuration.nix
  # (sda2), so no swapfile is defined here.

  # --- Audio: prefer built-in audio ---
  # Give PCI (built-in) audio higher priority so it's always the default.
  # USB outputs get about 1100 on their own, so the value has to be above that.
  home-manager.users.${config.user.username} = {
    xdg.configFile."wireplumber/wireplumber.conf.d/50-prefer-builtin-audio.conf".text = ''
      monitor.alsa.rules = [
        {
          matches = [
            { node.name = "~alsa_output.pci-*" }
          ]
          actions = {
            update-props = {
              priority.session = 1200
            }
          }
        }
      ]
    '';
  };

  # --- Firewall: no extra ports  ---
  networking.firewall.allowedTCPPorts = [ ];
  networking.firewall.allowedUDPPorts = [ ];
}
