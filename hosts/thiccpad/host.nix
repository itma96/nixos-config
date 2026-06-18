# hosts/thiccpad/host.nix - Capability profile for the Lenovo ThinkPad X230.
# Concrete values for the schema declared in modules/host.nix; read by shared
# modules via config.host.* (system) and osConfig.host.* (home-manager).
#
# gpu defaults to "intel" and gaming to false, which already suit this laptop;
# only the keyboard layout differs from the defaults.
{
  host = {
    gpu = "intel";
    keyboardLayout = "gb";   # drives X/XWayland, the SDDM greeter, and Hyprland
  };
}
