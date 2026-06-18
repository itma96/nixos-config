# hosts/larry-desktop/host.nix - Capability/setup profile for the NVIDIA desktop.
# Concrete values for the schema in modules/host.nix.
{
  host = {
    hostname = "larry-desktop";
    timezone = "Europe/London";
    keyboardLayout = "us";
    consoleKeyMap = "us";    
    locale = "en_GB.UTF-8";    
    gpu = "nvidia";             # nvidia driver stack lives in configuration.nix
    gaming = true;              # gaming profile enabled
    stateVersion = "25.05";     # installed at 25.05 -- do not change
  };
}
