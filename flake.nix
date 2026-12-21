{
  description = "Pixel Garden: Irish Edition, development environment";

  # Pinned by flake.lock. `nix develop` gives the same tools on any Mac or Linux box:
  #   Node (Vite, elm-test, elm-review and the Elm compiler come from package-lock.json)
  #   Elm 0.19.1 and elm-format, for editors and a compiler outside npm
  #   Python 3 with Pillow, for the generated art in art/gen and art/prototype
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.11";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs { inherit system; };
        python = pkgs.python3.withPackages (ps: [ ps.pillow ]);
      in
      {
        devShells.default = pkgs.mkShell {
          packages = [
            pkgs.nodejs_20 # matches the Pages workflow
            pkgs.elmPackages.elm
            pkgs.elmPackages.elm-format
            python
            pkgs.git
          ];
          shellHook = ''
            echo "pixel-garden: npm ci, then npm run dev | npx elm-test | python art/gen/sprites.py"
          '';
        };
      });
}
