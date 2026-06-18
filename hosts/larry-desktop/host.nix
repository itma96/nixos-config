# hosts/larry-desktop/host.nix - Capability/setup profile for the NVIDIA desktop.
# Concrete values for the schema in modules/host.nix.
{
  host = {
    hostname = "larry-desktop";
    stateVersion = "25.05";     # installed at 25.05 -- do not change
    gpu = "nvidia";             # nvidia driver stack lives in configuration.nix
    gaming = true;
    keyboardLayout = "us";
    consoleKeyMap = "us";
    timezone = "Europe/London";
    locale = "en_GB.UTF-8";
  };
}
