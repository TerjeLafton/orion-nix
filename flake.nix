{
  description = "Orion RSPS client (RuneLite-based universal jar)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = {
    self,
    nixpkgs,
  }: let
    systems = ["x86_64-linux"];
    forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
  in {
    packages = forAllSystems (
      pkgs: let
        lib = pkgs.lib;

        runtimeLibs = with pkgs; [
          libglvnd
          libx11
          libxext
          libxinerama
          libxrandr
          libxcursor
          libxi
          libxxf86vm
          libxrender
          libxtst
          alsa-lib
          fontconfig
          freetype
          zlib
        ];

        jdk = pkgs.jdk11;
        libs = lib.makeLibraryPath runtimeLibs;

        orion = pkgs.stdenv.mkDerivation (finalAttrs: {
          pname = "orion";
          version = "2026-10-27";

          src = pkgs.fetchurl {
            url = "https://d3upx5g0ypoe4y.cloudfront.net/Orion.jar";
            hash = "sha256-rTo6EFNeyWhfWsZiAC7Aqs8dAsiwTXht1XcbrXgb930=";
          };

          nativeBuildInputs = [pkgs.unzip];

          dontUnpack = true;

          installPhase = ''
            runHook preInstall

            install -Dm644 $src $out/share/orion/Orion.jar

            # Launcher icon ships inside the jar.
            install -Dm644 \
              <(unzip -p $src net/runelite/launcher/runelite_128.png) \
              $out/share/icons/hicolor/128x128/apps/orion.png

            mkdir -p $out/bin
            install -Dm755 ${
              pkgs.replaceVars ./wrapper.sh.in {
                inherit jdk libs;
                shell = pkgs.runtimeShell;
              }
            } $out/bin/orion

            install -Dm644 ${./orion.desktop} $out/share/applications/orion.desktop
            substituteInPlace $out/share/applications/orion.desktop \
              --replace-fail '@out@' "$out"

            runHook postInstall
          '';

          meta = {
            description = "Orion, a custom Old School RuneScape private server (RuneLite-based client)";
            homepage = "https://orion.ps";
            mainProgram = "orion";
            platforms = ["x86_64-linux"];
          };
        });
      in {
        default = orion;
        inherit orion;
      }
    );

    apps = forAllSystems (pkgs: {
      default = {
        type = "app";
        program = nixpkgs.lib.getExe self.packages.${pkgs.stdenv.hostPlatform.system}.default;
      };
    });

    overlays.default = final: prev: {
      orion = self.packages.${final.stdenv.hostPlatform.system}.default;
    };

    nixosModules.default = {
      config,
      lib,
      pkgs,
      ...
    }: {
      options.programs.orion.enable = lib.mkEnableOption "the Orion RSPS client";

      config = lib.mkIf config.programs.orion.enable {
        environment.systemPackages = [
          self.packages.${pkgs.stdenv.hostPlatform.system}.default
        ];
      };
    };

    homeManagerModules.default = {
      config,
      lib,
      pkgs,
      ...
    }: {
      options.programs.orion.enable = lib.mkEnableOption "the Orion RSPS client";

      config = lib.mkIf config.programs.orion.enable {
        home.packages = [
          self.packages.${pkgs.stdenv.hostPlatform.system}.default
        ];
      };
    };
  };
}
