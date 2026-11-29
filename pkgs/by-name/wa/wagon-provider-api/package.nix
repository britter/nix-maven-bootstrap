# The Apache Maven Wagon API (github.com/apache/maven-wagon).
#
# wagon-provider-api is the only wagon module maven's reactor needs at
# compile time: maven-compat's wagon managers program against the provider
# contract, while the concrete providers (wagon-file, wagon-http) are
# runtime dependencies of the distribution assembly. Wagon is its own
# upstream reactor; this fetches the wagon-3.5.3 tag and builds just the
# provider-api subtree (the parent pom is irrelevant without Maven, the
# module pom.xml itself is still needed for the jar's pom metadata).
#
# Compile classpath is plexus-utils only (easymock/junit are test scope).
# Pure JDK API otherwise; the released jar carries no Automatic-Module-Name.
{
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
  plexus-utils,
}:
buildJavaPackage {
  pname = "wagon-provider-api";
  version = "3.5.3";

  src = fetchFromGitHub {
    owner = "apache";
    repo = "maven-wagon";
    tag = "wagon-3.5.3";
    hash = "sha256-K/VvMXOijLg6XZt2sB249A8WvA8NPlGAPXBsuf3EnIw=";
  };

  subdir = "wagon-provider-api";

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "org.apache.maven.wagon";
  compileDependencies = [ plexus-utils ];
}
