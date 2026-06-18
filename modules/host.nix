# modules/host.nix - Host capability options schema (with sensible defaults).
#
# Declares the `host.*` namespace that describes what a machine *is* (GPU,
# whether it wants gaming packages, keyboard layout, ...). Modules branch on
# capabilities instead of hardcoded hostnames:
#   - system/NixOS modules read `config.host.*`
#   - home-manager modules read `osConfig.host.*` (the system config, passed
#     to home modules by home-manager when run as a NixOS module)
#
# This file is the *schema*. Each host supplies its concrete values in its own
# hosts/<name>/host.nix (overriding only what differs from these defaults), e.g.:
#
#   host = { gpu = "nvidia"; gaming = true; keyboardLayout = "us"; };
{ lib, ... }:
{
  options.host = {
    gpu = lib.mkOption {
      type = lib.types.enum [ "intel" "amd" "nvidia" ];
      default = "intel";
      description = ''
        Primary GPU vendor. Selects the matching GPU monitoring tool
        (nvtopPackages.<gpu>); host-specific driver config still lives in the
        host's own configuration.nix.
      '';
    };

    gaming = lib.mkEnableOption "gaming-related packages (Steam, Proton, gamescope, ...)";

    keyboardLayout = lib.mkOption {
      type = lib.types.str;
      default = "us";
      description = ''
        XKB keyboard layout. Single source of truth for the X/XWayland layout
        (services.xserver.xkb.layout), the SDDM greeter (XKB_DEFAULT_LAYOUT),
        and the Hyprland session (input.kb_layout).
      '';
    };
  };
}
