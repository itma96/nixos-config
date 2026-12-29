# hosts/thinpad/host.nix - Capability/setup profile for the Lenovo ThinkPad T450s.
# Overrides values in modules/host.nix; read by shared modules
# via config.host.* (system) and osConfig.host.* (home-manager).
{
  host = {
    hostname = "thinpad";
    timezone = "Europe/Bucharest";  
    keyboardLayout = "gb,us";
    consoleKeyMap = "uk";       # TTY
    locale = "en_US.UTF-8";    
    gpu = "intel";              # Intel HD 5500 (Broadwell) -> i965 VAAPI
    development = true;
    stateVersion = "26.11";     # set at install -- do not change casually    
  };
}
