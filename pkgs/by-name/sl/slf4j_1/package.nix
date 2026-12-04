{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "slf4j";
  version = "1.7.36";

  src = fetchFromGitHub {
    owner = "qos-ch";
    repo = "slf4j";
    tag = "v_1.7.36";
    hash = "sha256-A891wuusRHJJJHDTLqKgT6sRUFZQioAk1u1tpnbWbRY=";
  };

  dontUnpack = true;
  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    ln -s ${finalAttrs.src} $out/src
  '';

  passthru.modules = {
    # the no-op binding: the modello CLI's runtime silences slf4j with it
    slf4j-nop = buildJavaPackage {
      pname = "slf4j-nop";
      version = "1.7.36";
      inherit (finalAttrs) src;
      sourceRoot = "${finalAttrs.src.name}/slf4j-nop";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.slf4j";
      meta.license = lib.licenses.mit;
      compileDependencies = [ finalAttrs.passthru.modules.slf4j-api ];
    };

    slf4j-api = buildJavaPackage {
      pname = "slf4j-api";
      version = "1.7.36";
      inherit (finalAttrs) src;
      sourceRoot = "${finalAttrs.src.name}/slf4j-api";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.slf4j";
      meta.license = lib.licenses.mit;
      manifest."Automatic-Module-Name" = "org.slf4j";
      # upstream's pom deletes org/slf4j/impl ("slf4j-api's dummy
      # StaticLoggerBinder and StaticMarkerBinder") from target/classes via
      # antrun before packaging — the release jar ships no binding classes;
      # keeping them would make every 1.7 classpath report multiple bindings
      postBuild = ''
        rm -rf build/classes/org/slf4j/impl
      '';
    };
  };

  meta = {
    description = "SLF4J project; module jars under passthru.modules";
    license = lib.licenses.mit;
  };
})
