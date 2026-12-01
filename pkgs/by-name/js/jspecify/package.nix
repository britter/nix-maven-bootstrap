# The dist ships jspecify in lib/ as guava's nullness-annotation companion:
# guava's sources import it, and maven-resolver's (binary) httpclient pins it
# as a compile dep. Gradle-built upstream, so the pom hook has no pom.xml to
# embed — pom.properties only. Upstream's jar also carries a module-info and
# bnd OSGi manifest headers; the builder never compiles module-info and this
# repo builds no OSGi headers (same compromise as osgi-core).
{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage {
  pname = "jspecify";
  version = "1.0.1";

  src = fetchFromGitHub {
    owner = "jspecify";
    repo = "jspecify";
    tag = "v1.0.1";
    hash = "sha256-IqmQS9apXN8zpB/KoSjUuDYYPSEwpzvM+fskHXKzDWE=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "org.jspecify";

  meta.license = lib.licenses.asl20;

  # NullMarked's @Target references ElementType.MODULE, which --release 8
  # (the builder default) does not provide. Upstream keeps Java 8 bytecode by
  # compiling with Gradle's -source/-target (no platform filtering); we take
  # Java 9 bytecode instead — classpath consumers are unaffected.
  javaRelease = 9;
}
