{ pkgs, ... }:
let
  modello = pkgs.callPackage ./modello { };

  # Toolchain prefix; package attributes are supplied at the call site
  buildJavaPackage = import ./build-java-package {
    inherit (pkgs) lib stdenvNoCC jdk;
  };

  javax-inject = pkgs.callPackage ./javax-inject {
    inherit buildJavaPackage;
  };

  plexus-utils = pkgs.callPackage ./plexus-utils {
    inherit buildJavaPackage;
  };

  plexus-classworlds = pkgs.callPackage ./plexus-classworlds {
    inherit buildJavaPackage;
  };

  sisu = pkgs.callPackage ./sisu {
    inherit buildJavaPackage plexus-classworlds plexus-utils;
  };

  maven = pkgs.callPackage ./maven {
    inherit
      plexus-utils
      plexus-classworlds
      buildJavaPackage
      modello
      sisu
      ;
  };
in
{
  inherit
    plexus-utils
    modello
    plexus-classworlds
    sisu
    maven
    ;
}
