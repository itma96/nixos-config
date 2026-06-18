# hosts/larry-desktop/configuration.nix - Original NVIDIA/UEFI desktop.
# Now built on the shared modules/common.nix; this file carries only what is
# unique to this machine (UEFI boot, NVIDIA stack, printing, NAS, gaming ports).
#
# NOTE: this host is parked/reference - it cannot be built or verified from the
# thiccpad workflow (different hardware). Treat changes here as best-effort.
{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix # Auto-generated hardware config
    ./host.nix                   # this host's capability/setup profile (host.*)
    ./user.nix                   # this host's user identity (user.*)
    ./system-packages.nix        # desktop-only extra packages (NAS, printing)
    ./mounts.nix                 # NFS/SMB mounts
    ../../modules/common.nix     # shared system + home-manager base
    # ./ollama.nix               # Local AI model server (heavy build!)
  ];

  # --- Bootloader: systemd-boot (UEFI) ---
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # --- Firewall: Minecraft server ports (firewall itself enabled in common) ---
  networking.firewall.allowedTCPPorts = [ 25565 ];
  networking.firewall.allowedUDPPorts = [ 25565 ];

  # --- Printing: CUPS with Brother drivers + network discovery ---
  services.printing = {
    enable = true;
    drivers = with pkgs; [
      brlaser              # Brother laser printer driver (open source)
      brgenml1lpr          # Brother generic LPR driver
      brgenml1cupswrapper  # Brother generic CUPS wrapper
    ];
  };
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };

  # --- Graphics: NVIDIA (proprietary) + 32-bit for Steam/Proton ---
  hardware.graphics.enable32Bit = true;
  services.xserver.videoDrivers = [ "nvidia" ];
  services.xserver.screenSection = ''
    Option "Coolbits" "28"
  '';
  hardware.nvidia = {
    modesetting.enable = true;      # Required for Wayland
    open = false;                   # Proprietary driver (better gaming perf)
    nvidiaSettings = true;          # Include nvidia-settings GUI
    package = config.boot.kernelPackages.nvidiaPackages.stable;
    powerManagement.enable = true;
    powerManagement.finegrained = false;
  };
  services.udev.extraRules = ''
    KERNEL=="nvidia_uvm", OWNER="root", GROUP="video", MODE="0660"
    KERNEL=="nvidia*", OWNER="root", GROUP="video", MODE="0660"
    KERNEL=="nvidiactl", OWNER="root", GROUP="video", MODE="0660"
  '';
  systemd.services.gpu-undervolt = {
    description = "GPU Undervolting Service";
    after = [ "graphical-session.target" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "/run/current-system/sw/bin/nvidia-smi -lgc 1830";
      User = "root";
    };
  };

  # --- Swap (file) for memory pressure ---
  swapDevices = [ {
    device = "/var/lib/swapfile";
    size = 8 * 1024; # 8GB
  } ];

  # --- Ensure NFS state directories exist ---
  systemd.tmpfiles.rules = [
    "d /var/lib/nfs 0755 root root"
    "d /var/lib/nfs/sm 0755 root root"
    "d /var/lib/nfs/sm.bak 0755 root root"
  ];
}
