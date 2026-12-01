# Setup hook writing META-INF/maven/<groupId>/<artifactId>/pom.properties
# into build/classes, plus the module's pom.xml next to it — the layout
# maven-jar-plugin produces for upstream jars.
#
#   mavenGroupId       the module's Maven groupId (required); artifactId
#                      defaults to pname, version comes from version
#   mavenArtifactId    override when upstream's artifactId differs from
#                      pname (e.g. error_prone_annotations)
#
# Requires the calling derivation's buildPhase to populate build/classes and
# run `runHook postBuild`; the jar is packed from build/classes afterwards.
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
    license = lib.licenses.mit;
    platforms = lib.platforms.unix;
  };
}
