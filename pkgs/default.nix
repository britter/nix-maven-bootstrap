{ pkgs, ... }:
let
  modello = pkgs.callPackage ./modello { };

  # Toolchain prefix; package attributes are supplied at the call site
  buildJavaPackage = import ./build-java-package {
    inherit (pkgs) lib stdenvNoCC jdk;
  };

  annotation-processor-hook = pkgs.callPackage ./annotation-processor-hook { };

  maven-pom-hook = pkgs.callPackage ./maven-pom-hook { };

  process-resources-hook = pkgs.callPackage ./process-resources-hook { };

  javax-inject = pkgs.callPackage ./javax-inject {
    inherit buildJavaPackage maven-pom-hook;
  };

  asm = pkgs.callPackage ./asm {
    inherit buildJavaPackage maven-pom-hook;
  };

  slf4j-1 = pkgs.callPackage ./slf4j-1 { inherit buildJavaPackage maven-pom-hook; };
  slf4j-2 = pkgs.callPackage ./slf4j-2 { inherit buildJavaPackage maven-pom-hook; };

  plexus-utils = pkgs.callPackage ./plexus-utils {
    inherit buildJavaPackage maven-pom-hook;
  };

  plexus-classworlds = pkgs.callPackage ./plexus-classworlds {
    inherit buildJavaPackage maven-pom-hook;
  };

  sisu = pkgs.callPackage ./sisu {
    inherit buildJavaPackage maven-pom-hook asm javax-inject plexus-classworlds plexus-utils;
    slf4j-api = slf4j-1.passthru.modules.slf4j-api;
  };

  maven-resolver = pkgs.callPackage ./maven-resolver {
    inherit buildJavaPackage maven-pom-hook javax-inject annotation-processor-hook sisu;
    slf4j-api = slf4j-2.passthru.modules.slf4j-api;
  };

  plexus-interpolation = pkgs.callPackage ./plexus-interpolation {
    inherit buildJavaPackage maven-pom-hook;
  };

  plexus-cipher = pkgs.callPackage ./plexus-cipher {
    inherit buildJavaPackage maven-pom-hook javax-inject sisu;
  };

  plexus-sec-dispatcher = pkgs.callPackage ./plexus-sec-dispatcher {
    inherit
      buildJavaPackage
      modello
      maven-pom-hook
      javax-inject
      plexus-cipher
      plexus-utils
      sisu
      ;
  };

  wagon-provider-api = pkgs.callPackage ./wagon-provider-api {
    inherit buildJavaPackage maven-pom-hook plexus-utils;
  };

  maven = pkgs.callPackage ./maven {
    inherit
      asm
      javax-inject
      maven-resolver
      plexus-utils
      plexus-classworlds
      plexus-interpolation
      plexus-cipher
      plexus-sec-dispatcher
      wagon-provider-api
      buildJavaPackage
      modello
      annotation-processor-hook
      maven-pom-hook
      process-resources-hook
      sisu
      ;
    slf4j-api = slf4j-2.passthru.modules.slf4j-api;
    slf4j-simple = slf4j-2.passthru.modules.slf4j-simple;
  };
in
{
  inherit
    annotation-processor-hook
    maven-pom-hook
    javax-inject
    asm
    slf4j-1
    slf4j-2
    maven-resolver
    plexus-utils
    modello
    plexus-classworlds
    sisu
    plexus-interpolation
    plexus-cipher
    plexus-sec-dispatcher
    wagon-provider-api
    maven
    ;
}
