{
  description = "Nix Flake producing Apache Maven from source without requiring Apache Maven";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
  };

  outputs = inputs: {
    devShells = builtins.mapAttrs (_system: pkgs: {
      default = pkgs.mkShell {
        packages = [
          pkgs.hello
        ];
      };
    }) inputs.nixpkgs.legacyPackages;
    packages = builtins.mapAttrs (
      system: pkgs: import ./pkgs { inherit pkgs; }
    ) inputs.nixpkgs.legacyPackages;
  };
}
