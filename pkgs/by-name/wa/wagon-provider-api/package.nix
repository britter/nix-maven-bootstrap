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
