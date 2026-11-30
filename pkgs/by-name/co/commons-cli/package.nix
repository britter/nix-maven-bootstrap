# Apache Commons CLI (github.com/apache/commons-cli), 1.11.0.
#
# maven-embedder's CLI parsing (CLIManager, MavenCli); pinned as
# commonsCliVersion in maven's root pom. The repo root IS the module: no
# subdir, the checkout's own pom.xml is the artifact's pom (maven-pom-hook
# embeds it). groupId stays the legacy `commons-cli`, not
# org.apache.commons. Zero compile dependencies — the pom's dependencies
# (junit-jupiter, commons-io, commons-text, mockito) are all test scope.
# Automatic-Module-Name from the pom's commons.module.name property.
{
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage {
  pname = "commons-cli";
  version = "1.11.0";

  src = fetchFromGitHub {
    owner = "apache";
    repo = "commons-cli";
    tag = "rel/commons-cli-1.11.0";
    hash = "sha256-1cKgH08bQBxK4O9Pra6XFf+DiXeYLj6BYNYyrmbMPOs=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "commons-cli";

  manifest."Automatic-Module-Name" = "org.apache.commons.cli";
}
