{
  description = "Node.js Development Environment";
  
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { nixpkgs, flake-utils, ... }:
    flake-utils.lib.eachDefaultSystem (system:
      let pkgs = nixpkgs.legacyPackages.${system};
      in {
        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            nodejs_24     # LTS; includes npm
            yarn
            pnpm

            # Editor and CLI tooling. Project dependencies (vite, jest,
            # @types/node, ...) belong in package.json.
            typescript
            nodemon
            eslint
            prettier
          ];
          
          shellHook = ''
            echo "⚡ Node.js environment loaded"
            echo "Node: $(node --version)"
            echo "NPM: $(npm --version)"
            echo "Available: TypeScript, ESLint, Prettier, nodemon"
            export PROJECT_ROOT=$PWD
            
            # Set npm cache to local directory
            export NPM_CONFIG_CACHE=$PWD/.npm-cache
            
            # Create package.json if it doesn't exist
            if [ ! -f "package.json" ]; then
              echo "💡 Run 'npm init' to create package.json"
            fi
            
            echo "📦 Package managers available: npm, yarn, pnpm"
          '';
        };
      });
}