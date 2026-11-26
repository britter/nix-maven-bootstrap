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
    inherit buildJavaPackage javax-inject plexus-classworlds plexus-utils;
  };

  plexus-interpolation = pkgs.callPackage ./plexus-interpolation {
    inherit buildJavaPackage;
  };

  plexus-cipher = pkgs.callPackage ./plexus-cipher {
    inherit buildJavaPackage javax-inject sisu;
  };

  plexus-sec-dispatcher = pkgs.callPackage ./plexus-sec-dispatcher {
    inherit
      buildJavaPackage
      modello
      javax-inject
      plexus-cipher
      plexus-utils
      sisu
      ;
  };

  maven = pkgs.callPackage ./maven {
    inherit
      javax-inject
      plexus-utils
      plexus-classworlds
      plexus-interpolation
      plexus-sec-dispatcher
      buildJavaPackage
      modello
      sisu
      ;
  };
in
{
  inherit
    javax-inject
    plexus-utils
    modello
    plexus-classworlds
    sisu
    plexus-interpolation
    plexus-cipher
    plexus-sec-dispatcher
    maven
    ;
}
