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
    slf4j-api = buildJavaPackage {
      pname = "slf4j-api";
      version = "1.7.36";
      inherit (finalAttrs) src;
      subdir = "slf4j-api";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.slf4j";
      meta.license = lib.licenses.mit;
      manifest."Automatic-Module-Name" = "org.slf4j";
    };
  };

  meta = {
    description = "SLF4J project; module jars under passthru.modules";
    license = lib.licenses.mit;
  };
})
