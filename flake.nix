{
  inputs = {
    nixpkgs = {
      type = "github";
      owner = "NixOS";
      repo = "nixpkgs";
      ref = "nixos-unstable";
    };
    mnw = {
      type = "github";
      owner = "gerg-l";
      repo = "mnw";
    };
    systems = {
      type = "github";
      owner = "nix-systems";
      repo = "default";
    };
  };

  outputs =
    {
      nixpkgs,
      mnw,
      systems,
      self,
    }@inputs:
    let
      inherit (nixpkgs) lib;
      eachSystem = nixpkgs.lib.genAttrs (import systems);
    in
    {
      mnwModules = {
        lz-n.imports = [
          (lib.modules.importApply ./lz-n.nix self.lib)
          ./declarative-plugin.nix
        ];
        ordered.imports = [
          (lib.modules.importApply ./ordered.nix self.lib)
          ./declarative-plugin.nix
        ];
        declarative-plugin = ./declarative-plugin.nix;

      };
      packages = eachSystem (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = mnw.lib.wrap { inherit pkgs inputs; } {
            imports = [
              self.mnwModules.lz-n
              (lib.modules.importApply ./ordered.nix self.lib)
              ./config.nix
            ];
          };
        }
      );
      lib = import ./lib lib;
    };
}
