# system-packages.nix - Desktop-only extra packages.
# Podman, fonts and the lean base packages come from modules/common.nix; this
# file only adds what's unique to this machine (NAS clients, printing helpers).
{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    nfs-utils      # NFS filesystem support
    cifs-utils     # SMB/CIFS filesystem support
    openvpn        # OpenVPN client
    ghostscript    # Required for CUPS print preview generation
    poppler_utils  # PDF conversion tools for print preview
  ];
}
