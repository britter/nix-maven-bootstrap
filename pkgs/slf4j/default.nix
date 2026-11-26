# The SLF4J project (github.com/qos-ch/slf4j).
#
# slf4j-api is the logging facade compiled against by sisu and maven
# modules; jcl-over-slf4j follows later (the dist ships both). The two pins
# in this tree differ — sisu 1.1.2 pins 1.7.36, maven's tag pins 2.0.20 — so
# this file is parameterized by version and instantiated twice in
# pkgs/default.nix (slf4j-1, slf4j-2).
#
# slf4j-api has zero compile dependencies. The 2.0.x series ships a
# multi-release module-info under src/main/java9, which the builder skips;
# only the 1.7.36 jar carries an Automatic-Module-Name manifest attribute.
{
  stdenvNoCC,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
  version,
}:
let
  hashes = {
    "1.7.36" = "sha256-A891wuusRHJJJHDTLqKgT6sRUFZQioAk1u1tpnbWbRY=";
    "2.0.20" = "sha256-+6K9qkZwCsBIZ1vyAl+Ai+bSZLP1a/GMklPNBBZBkuw=";
  };
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "slf4j";
  inherit version;

  # The monorepo source is shared by all modules; fetchFromGitHub is
  # content-addressed, so every module unpacks the same store path.
  src = fetchFromGitHub {
    owner = "qos-ch";
    repo = "slf4j";
    tag = "v_${version}";
    hash = hashes.${version};
  };

  dontUnpack = true;
  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    ln -s ${finalAttrs.src} $out/src
  '';

  passthru.modules = {
    slf4j-api = buildJavaPackage ({
      pname = "slf4j-api";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "slf4j-api";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.slf4j";
    } // (
      if version == "1.7.36"
      then { automaticModuleName = "org.slf4j"; }
      else { }
    ));
  };

  meta = {
    description = "SLF4J project; module jars under passthru.modules";
  };
})
