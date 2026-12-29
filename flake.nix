{
  description = "andrei's NixOS configuration (multi-host)";

  inputs = {
    # -------------------------------------------------------------------------
    # Core
    # -------------------------------------------------------------------------
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    catppuccin.url = "github:catppuccin/nix/d75e3fe67f49728cb5035bc791f4b9065ff3a2c9";

    nix-snapd.url = "github:nix-community/nix-snapd";
    nix-snapd.inputs.nixpkgs.follows = "nixpkgs";

    # -------------------------------------------------------------------------
    # Host-specific
    # -------------------------------------------------------------------------
    # thiccpad, thinpad:
    herdr.url = "github:ogulcancelik/herdr";
    herdr.inputs.nixpkgs.follows = "nixpkgs-unstable";
  };

  outputs = { self, nixpkgs, nixpkgs-unstable, home-manager, catppuccin, ... }@inputs:
    let
      theme = import ./theme/theme.nix;
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      pkgs-unstable = import nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true;
      };
    in
    {
      # `nix fmt` formats the tree with the official RFC 166 formatter.
      formatter.${system} = pkgs.nixfmt;

      # Lint checks, run by `nix flake check` (and CI): statix for Nix
      # anti-patterns, deadnix for dead/unused code.
      checks.${system} = {
        statix = pkgs.runCommand "statix-check" { nativeBuildInputs = [ pkgs.statix ]; } ''
          cd ${self}
          statix check .
          touch $out
        '';
        deadnix = pkgs.runCommand "deadnix-check" { nativeBuildInputs = [ pkgs.deadnix ]; } ''
          # hardware-configuration.nix is auto-generated, not hand-maintained.
          deadnix --fail --exclude ${self}/hosts/*/hardware-configuration.nix -- ${self}
          touch $out
        '';
      };

      # Development templates, usable from anywhere without a local clone:  
      # nix flake init -t github:itma96/nixos-config#python-ml
      # (locally, dev-init <name> copies the same files from the built system)
      templates = {
        python-ml = {
          path = ./dev-templates/python-ml;
          description = "Python ML environment (numpy, pandas, scikit-learn, matplotlib, jupyter, opencv)";
        };
        python-web = {
          path = ./dev-templates/python-web;
          description = "Python web environment (flask, django, fastapi, sqlalchemy, postgresql, redis)";
        };
        nodejs = {
          path = ./dev-templates/nodejs;
          description = "Node.js/TypeScript environment (nodejs, typescript, eslint, prettier, yarn, pnpm)";
        };
      };

      nixosConfigurations = {
        # --- Lenovo ThinkPad X230 (coreboot + SeaBIOS, legacy boot) ---
        thiccpad = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs pkgs-unstable theme catppuccin; };
          modules = [
            ./hosts/thiccpad/configuration.nix
            home-manager.nixosModules.home-manager
            catppuccin.nixosModules.catppuccin
            inputs.nix-snapd.nixosModules.default
          ];
        };

        # --- Lenovo ThinkPad T450s (UEFI) ---
        thinpad = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs pkgs-unstable theme catppuccin; };
          modules = [
            ./hosts/thinpad/configuration.nix
            home-manager.nixosModules.home-manager
            catppuccin.nixosModules.catppuccin
            inputs.nix-snapd.nixosModules.default
          ];
        };
      };
    };
}
