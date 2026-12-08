{
  description = "scrcpy-gui: tray app for mirroring and browsing Android devices with scrcpy";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      # Builds Slint and the app with any package set, so the overlay and the
      # NixOS module use the system's nixpkgs rather than this flake's.
      mkPackages = pkgs: rec {
        slint-cpp = pkgs.callPackage ./packaging/nix/slint-cpp.nix { };
        scrcpy-gui = pkgs.callPackage ./packaging/nix/scrcpy-gui.nix {
          inherit slint-cpp;
          src = self;
        };
      };
    in
    {
      packages = forAllSystems (pkgs: mkPackages pkgs // {
        default = (mkPackages pkgs).scrcpy-gui;
      });

      apps = forAllSystems (pkgs: {
        default = {
          type = "app";
          program = "${self.packages.${pkgs.stdenv.hostPlatform.system}.scrcpy-gui}/bin/scrcpy-ui";
        };
      });

      # Adds pkgs.scrcpy-gui.
      overlays.default = final: prev: { inherit (mkPackages final) scrcpy-gui; };

      # programs.scrcpy-gui.{enable,package,autostart}
      nixosModules.default = import ./packaging/nix/module.nix { inherit mkPackages; };

      # `nix develop`: the build tools plus a Nix-built Slint, so CMake skips
      # downloading and compiling Slint.
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          inputsFrom = [ self.packages.${pkgs.stdenv.hostPlatform.system}.scrcpy-gui ];
          packages = [ pkgs.scrcpy pkgs.android-tools ];
        };
      });
    };
}
