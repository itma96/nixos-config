# modules/defaults.nix - Host capability options with sensible defaults.
#
# Declares the `host.*` namespace that describes what a machine *is* (GPU,
# whether it wants gaming packages, keyboard layout, ...). Shared modules read
# `config.host.*` and branch on capabilities instead of hardcoded hostnames.
#
# Each host overrides only what differs from these defaults in its own
# configuration.nix, e.g.:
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
