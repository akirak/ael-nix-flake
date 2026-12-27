{
  inputs = {
    ael = {
      url = "github:0xff-ai/ael/v0.3.0";
      flake = false;
    };
  };

  outputs =
    { nixpkgs, ... }@inputs:
    let
      eachSystem =
        f:
        nixpkgs.lib.genAttrs nixpkgs.lib.systems.flakeExposed (
          system: f system nixpkgs.legacyPackages.${system}
        );
    in
    {
      packages = eachSystem (
        _system: pkgs: rec {
          default = ael;

          ael = pkgs.callPackage ./package.nix {
            src = inputs.ael;
            version = "0.3.0";
          };

          ael-skills = pkgs.stdenvNoCC.mkDerivation {
            pname = "ael-skills";
            version = "0.3.0";
            src = inputs.ael + "/skills";

            dontConfigure = true;
            dontBuild = true;

            installPhase = ''
              runHook preInstall

              mkdir -p "$out"
              cp -r . "$out"/

              runHook postInstall
            '';
          };
        }
      );

      checks = eachSystem (system: _pkgs: inputs.self.packages.${system});
    };
}
