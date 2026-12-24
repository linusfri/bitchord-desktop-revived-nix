{
  description = "BitChord Desktop Revived, built from source";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: {
        bitchord-desktop-revived = pkgs.callPackage ./package.nix { };
        default = self.packages.${pkgs.stdenv.hostPlatform.system}.bitchord-desktop-revived;
      });

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = [
            (pkgs.writeShellApplication {
              name = "update-version";
              runtimeInputs = with pkgs; [
                coreutils
                curl
                git
                gnugrep
                gnused
                jq
              ];
              text = builtins.readFile ./update-version.sh;
            })
          ];
        };
      });

      apps = forAllSystems (pkgs: {
        default = {
          type = "app";
          program = nixpkgs.lib.getExe self.packages.${pkgs.stdenv.hostPlatform.system}.bitchord-desktop-revived;
          meta.description = "Run BitChord Desktop Revived";
        };
      });

      overlays.default = final: prev: {
        bitchord-desktop-revived = final.callPackage ./package.nix { };
      };
    };
}
