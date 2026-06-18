# hosts/larry-desktop/host.nix - Capability profile for the NVIDIA desktop.
# Concrete values for the schema declared in modules/host.nix; read by shared
# modules via config.host.* (system) and osConfig.host.* (home-manager).
{
  host = {
    gpu = "nvidia";
    gaming = true;
    keyboardLayout = "us";
  };
}
