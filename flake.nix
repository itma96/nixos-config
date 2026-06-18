{
  description = "andrei's NixOS configuration (multi-host)";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    catppuccin.url = "github:catppuccin/nix/d75e3fe67f49728cb5035bc791f4b9065ff3a2c9";
  };

  outputs = { self, nixpkgs, nixpkgs-unstable, home-manager, catppuccin, ... }@inputs:
    let
      theme = import ./theme/theme.nix;
      system = "x86_64-linux";
      pkgs-unstable = import nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true;
      };
    in
    {
      nixosConfigurations = {
        # --- Lenovo ThinkPad X230 (coreboot + SeaBIOS, legacy boot) ---
        thiccpad = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = {
            inherit inputs pkgs-unstable theme catppuccin;
            hostname = "thiccpad";   # username/identity now lives in hosts/thiccpad/user.nix
          };
          modules = [
            ./hosts/thiccpad/configuration.nix
            home-manager.nixosModules.home-manager
            catppuccin.nixosModules.catppuccin
          ];
        };

        # --- Original desktop config: parked (NVIDIA/UEFI), relocated ---
        larry-desktop = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs pkgs-unstable theme catppuccin; };
          modules = [
            ./hosts/larry-desktop/configuration.nix
            home-manager.nixosModules.home-manager
            catppuccin.nixosModules.catppuccin
          ];
        };
      };
    };
}
