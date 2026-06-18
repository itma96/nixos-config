# hosts/thiccpad/host.nix - Capability/setup profile for the Lenovo ThinkPad X230.
# Concrete values for the schema in modules/host.nix; read by shared modules
# via config.host.* (system) and osConfig.host.* (home-manager).
{
  host = {
    hostname = "thiccpad";
    timezone = "Europe/Bucharest";  
    keyboardLayout = "gb";      # X/XWayland, SDDM greeter, Hyprland
    consoleKeyMap = "uk";       # TTY
    locale = "en_US.UTF-8";    
    gpu = "intel";              # Intel HD 4000 (Ivy Bridge) -> i965 VAAPI
    stateVersion = "26.05";     # set at install -- do not change casually    
  };
}
