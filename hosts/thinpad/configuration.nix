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
      # Two batteries: BAT0 internal, BAT1 removable.
      # Battery longevity: stop charging at 80%, resume below 75%.
      START_CHARGE_THRESH_BAT0 = 75;
      STOP_CHARGE_THRESH_BAT0 = 80;
      START_CHARGE_THRESH_BAT1 = 75;
      STOP_CHARGE_THRESH_BAT1 = 80;
    };
  };
  services.thermald.enable = true;
  security.polkit.enablePkexecWrapper = true; # GParted uses pkexec
  powerManagement.enable = true;

  # --- Audio: prefer built-in audio ---
  # Give PCI (built-in) audio higher priority so it's always the default.
  home-manager.users.${config.user.username} = {
    # Shows the password prompt that GParted needs.
    services.hyprpolkitagent.enable = true;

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
