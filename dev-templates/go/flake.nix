{
  description = "Go Development Environment";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { nixpkgs, flake-utils, ... }:
    flake-utils.lib.eachDefaultSystem (system:
      let pkgs = nixpkgs.legacyPackages.${system};
      in {
        devShells.default = pkgs.mkShell {
          packages = with pkgs; [
            go
            gopls
            delve
            golangci-lint
          ];

          # Delve builds without optimization, which fortify doesn't support
          hardeningDisable = [ "fortify" ];

          shellHook = ''
            echo "🐹 Go environment loaded: $(go version)"
          '';
        };
      });
}
