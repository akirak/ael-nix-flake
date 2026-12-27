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

          ael-skills = pkgs.copyPathToStore (inputs.ael + "/skills");
        }
      );

      checks = eachSystem (system: _pkgs: inputs.self.packages.${system});
    };
}
