# Apache Commons Codec (github.com/apache/commons-codec), 1.23.0.
#
# maven-resolver-transport-apache compiles against it (URLCodec for
# FileAuthenticationParser/TransporterProvider wiring); pinned in the
# transport-apache pom. The repo root IS the module: no subdir, the
# checkout's own pom.xml is the artifact's pom. groupId stays the legacy
# `commons-codec`, not org.apache.commons. Zero compile dependencies —
# the pom's dependencies (commons-lang3, commons-io, junit-jupiter) are
# all test scope. Automatic-Module-Name from the pom's manifestEntries
# (commons.module.name property).
{
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage {
  pname = "commons-codec";
  version = "1.23.0";

  src = fetchFromGitHub {
    owner = "apache";
    repo = "commons-codec";
    tag = "rel/commons-codec-1.23.0";
    hash = "sha256-qLzAFW5FePx33QyDx269hRB0uMabJ7V8PU5BUXKt5PU=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "commons-codec";

  manifest."Automatic-Module-Name" = "org.apache.commons.codec";
}
