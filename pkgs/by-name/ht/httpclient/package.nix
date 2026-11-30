{
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
  commons-codec,
  httpcore,
  jcl-over-slf4j,
}:
buildJavaPackage {
  pname = "httpclient";
  version = "4.5.14";

  src = fetchFromGitHub {
    owner = "apache";
    repo = "httpcomponents-client";
    tag = "rel/v4.5.14";
    hash = "sha256-WrOA/EQ+Y3HWkYXQgiEdTcfYyZ+16aIJ0HCwiYISxEY=";
  };

  subdir = "httpclient";

  # upstream compiles a second source root — src/main/java-deprecated, the
  # pre-4.3 API kept for binary compatibility, added by
  # build-helper-maven-plugin — and the dist jar carries those classes; fold
  # it into the build via the builder's extra-sources channel
  preBuild = ''
    mkdir -p build/generated-sources
    cp -r httpclient/src/main/java-deprecated/. build/generated-sources/
  '';

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "org.apache.httpcomponents";
  # the pom's commons-logging compile dep never ships in the dist; the
  # source-built jcl-over-slf4j stands in — the same API, and the jar lib/
  # actually provides at runtime (resolver's transport-apache excludes
  # commons-logging from this artifact for the same reason)
  compileDependencies = [
    commons-codec
    httpcore
    jcl-over-slf4j
  ];
}
