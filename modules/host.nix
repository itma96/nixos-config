# modules/host.nix - Host options schema (with sensible defaults).
#
# Declares the `host.*` namespace that describes what a machine *is* (GPU,
# whether it wants gaming packages, keyboard layout, ...). Modules branch on
# capabilities instead of hardcoded hostnames:
#   - system/NixOS modules read `config.host.*`
#   - home-manager modules read `osConfig.host.*` (the system config, passed
#     to home modules by home-manager when run as a NixOS module)
#
# Each host supplies its concrete values in its own
# hosts/<name>/host.nix (overriding only what's needed)
# e.g.: host = { gpu = "nvidia"; gaming = true; keyboardLayout = "us"; };
{ lib, ... }:

{
  options.host = {
    # ---------------------------------------------------------------------------
    # Identity & State
    # ---------------------------------------------------------------------------
    hostname = lib.mkOption {
      type = lib.types.str;
      description = "System hostname (networking.hostName).";
    };

    # ---------------------------------------------------------------------------
    # Locale & Input
    # ---------------------------------------------------------------------------
    timezone = lib.mkOption {
      type = lib.types.str;
      default = "UTC";
      description = "System timezone (time.timeZone).";
    };

    locale = lib.mkOption {
      type = lib.types.str;
      default = "en_US.UTF-8";
      description = "Default locale (i18n.defaultLocale).";
    };

    consoleKeyMap = lib.mkOption {
      type = lib.types.str;
      default = "us";
      description = "TTY console keymap (console.keyMap); naming differs from keyboardLayout.";
    };

    keyboardLayout = lib.mkOption {
      type = lib.types.str;
      default = "us";
      description = ''
        XKB keyboard layout. Single source of truth for the X/XWayland layout
        (services.xserver.xkb.layout), the SDDM greeter (XKB_DEFAULT_LAYOUT),
        and the Hyprland session (input.kb_layout).

        May be a comma-separated list to enable multiple switchable layouts
        (e.g. "gb,us"); the first entry is the default. In Hyprland, cycle
        between them with `hyprctl switchxkblayout` (wired to the waybar layout
        button). keyboardVariant is positional and comma-separated to match.
      '';
    };

    keyboardVariant = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = ''
        XKB keyboard variant (e.g. "intl", "dvorak"; "" for the default).
        Applied alongside keyboardLayout to X/XWayland (services.xserver.xkb.variant),
        the SDDM greeter (XKB_DEFAULT_VARIANT) and Hyprland (input.kb_variant).
      '';
    };

    # ---------------------------------------------------------------------------
    # Hardware Capabilities
    # ---------------------------------------------------------------------------
    gpu = lib.mkOption {
      type = lib.types.enum [ "intel" "amd" "nvidia" ];
      default = "intel";
      description = ''
        Primary GPU vendor. Selects the matching GPU monitoring tool
        (nvtopPackages.<gpu>); host-specific driver config still lives in the
        host's own configuration.nix.
      '';
    };

    # ---------------------------------------------------------------------------
    # Profiles
    # ---------------------------------------------------------------------------
    gaming = lib.mkEnableOption "gaming-related packages (Steam, Proton, gamescope, ...)";

    # ---------------------------------------------------------------------------
    # State
    # ---------------------------------------------------------------------------
    stateVersion = lib.mkOption {
      type = lib.types.str;
      description = ''
        NixOS/home-manager state version, fixed at install time. Do NOT change
        it casually -- it pins stateful defaults to the original install.
      '';
    };
  };
}
