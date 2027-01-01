# configuration.nix - Lenovo ThinkPad T450s
{ config, ... }:

{
  imports = [
    ./hardware-configuration.nix # Auto-generated hardware config
    ./host.nix                   # host's options (host.*)
    ./user.nix                   # host's user identity (user.*)
    ./system-packages.nix        # extra packages
    ../../modules/common.nix     # shared system + home-manager base
  ];  

  # --- Bootloader: systemd-boot (UEFI) ---
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # --- Power management ---
  services.tlp = {
    enable = true;
    settings = {
      CPU_SCALING_GOVERNOR_ON_AC = "performance";
      CPU_SCALING_GOVERNOR_ON_BAT = "powersave";
      # powersave stays at the minimum speed: 1.4 GHz on battery (values in kHz).
      CPU_SCALING_MIN_FREQ_ON_AC = 500000;
      CPU_SCALING_MIN_FREQ_ON_BAT = 1400000;
      # Two batteries: BAT0 internal, BAT1 removable.
      # Battery longevity: stop charging at 80%, resume below 75%.
      START_CHARGE_THRESH_BAT0 = 75;
      STOP_CHARGE_THRESH_BAT0 = 80;
      START_CHARGE_THRESH_BAT1 = 75;
      STOP_CHARGE_THRESH_BAT1 = 80;
    };
  };
  services.thermald.enable = true;
  powerManagement.enable = true;
  security.polkit.enablePkexecWrapper = true;

  # Second drive (M.2 SSD)
  fileSystems."/mnt/data" = {
    device = "/dev/disk/by-label/data";
    fsType = "ext4";
    options = [ "nofail" "x-systemd.device-timeout=5s" ];
  };

  home-manager.users.${config.user.username} = {
    # Enable the graphical Polkit authentication agent.
    services.hyprpolkitagent.enable = true;

    # Give PCI (built-in) audio higher priority so it's always the default.
    xdg.configFile."wireplumber/wireplumber.conf.d/50-prefer-builtin-audio.conf".text = ''
      monitor.alsa.rules = [
        {
          matches = [
            { node.name = "~alsa_output.pci-*" }
          ]
          actions = {
            update-props = {
              priority.session = 1000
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
