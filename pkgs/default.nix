{ pkgs, ... }:
let
  modello = pkgs.callPackage ./modello { };

  # Toolchain prefix; package attributes are supplied at the call site
  buildJavaPackage = import ./build-java-package {
    inherit (pkgs) lib stdenvNoCC jdk;
  };

  plexus-utils = pkgs.callPackage ./plexus-utils {
    inherit buildJavaPackage;
  };

  maven-modules = import ./maven-modules {
    inherit (pkgs) fetchFromGitHub;
    inherit plexus-utils buildJavaPackage modello;
  };
in
{
  inherit plexus-utils modello;
} // maven-modules
