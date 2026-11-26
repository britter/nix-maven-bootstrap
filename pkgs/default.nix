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

  plexus-classworlds = pkgs.callPackage ./plexus-classworlds {
    inherit buildJavaPackage;
  };

  maven = pkgs.callPackage ./maven {
    inherit
      plexus-utils
      plexus-classworlds
      buildJavaPackage
      modello
      ;
  };
in
{
  inherit
    plexus-utils
    modello
    plexus-classworlds
    maven
    ;
}
