# Maven POM metadata setup hook.
#
# Writes META-INF/maven/<groupId>/<artifactId>/pom.properties into
# build/classes (postBuild, before the jar is packed) and copies the module's
# own pom.xml next to it — the same layout maven-jar-plugin produces for
# upstream jars. maven's runtime reads pom.properties to report its own
# version (DefaultRuntimeInformation).
#
# Sourced automatically when `maven-pom-hook` is listed in nativeBuildInputs.
# Configured through environment variables, typically set as derivation
# attributes:
#
#   mavenGroupId   the module's Maven groupId; artifactId and version come
#                  from the derivation's pname and version. Required: the
#                  hook fails the build when it is unset.
#
# Requirements on the calling derivation:
#   - its buildPhase must populate build/classes (created if absent) and run
#     `runHook postBuild`
#   - the jar must be packed from build/classes afterwards (installPhase)
{
  lib,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  pname = "maven-pom-hook";
  version = "1.0";

  dontUnpack = true;

  installPhase = ''
    mkdir -p $out/nix-support
    cp ${./setup-hook.sh} $out/nix-support/setup-hook
  '';

  meta = {
    description = "Setup hook writing META-INF/maven pom.properties + pom.xml into the jar";
    platforms = lib.platforms.unix;
  };
}
