{ pkgs, ... }: rec {
  plexus-utils = pkgs.callPackage ./plexus-utils { };
  modello = pkgs.callPackage ./modello { };
  maven = pkgs.callPackage ./maven { inherit plexus-utils modello; };
}
