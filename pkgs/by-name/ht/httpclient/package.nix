{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
  filter-resources-hook,
  commons-codec,
  httpcore,
  jcl-over-slf4j,
}:
# The build downloads the public suffix list at build time
# (download-maven-plugin, generate-sources) into mozilla/. The dist's jar
# carries the 2022-11-29 state of the list; that snapshot is publicsuffix/list
# commit c3b82a80, whose public_suffix_list.dat is byte-identical to the file
# upstream's jar embeds.
let
  public-suffix-list = fetchFromGitHub {
    owner = "publicsuffix";
    repo = "list";
    rev = "c3b82a80d8b54576740862747532359033ebb744";
    hash = "sha256-j6VgkBRxJwTFp2gZ44/rcM1p7o3G/5OnLGI1uBdO3r4=";
  };
in
buildJavaPackage (finalAttrs: {
  pname = "httpclient";
  version = "4.5.14";

  src = fetchFromGitHub {
    owner = "apache";
    repo = "httpcomponents-client";
    tag = "rel/v4.5.14";
    hash = "sha256-WrOA/EQ+Y3HWkYXQgiEdTcfYyZ+16aIJ0HCwiYISxEY=";
  };

  sourceRoot = "${finalAttrs.src.name}/httpclient";

  # upstream compiles a second source root — src/main/java-deprecated, the
  # pre-4.3 API kept for binary compatibility, added by
  # build-helper-maven-plugin — and the dist jar carries those classes; fold
  # it into the build via the builder's extra-sources channel
  preBuild = ''
    mkdir -p build/generated-sources
    cp -r src/main/java-deprecated/. build/generated-sources/
  '';

  nativeBuildInputs = [
    maven-pom-hook
    filter-resources-hook
  ];
  mavenGroupId = "org.apache.httpcomponents";

  meta.license = lib.licenses.asl20;

  # version.properties carries ${pom.version} (filtered upstream) and
  # ${mvn.timestamp} (upstream ships it unfiltered — inert, stays raw)
  resourceFilterVars."pom.version" = "4.5.14";
  # upstream's download-maven-plugin lands the list at
  # target/classes/mozilla/public-suffix-list.txt; the jar packs from
  # build/classes after postBuild
  postBuild = ''
    mkdir -p build/classes/mozilla
    cp ${public-suffix-list}/public_suffix_list.dat \
      build/classes/mozilla/public-suffix-list.txt
  '';
  # the pom's commons-logging compile dep never ships in the dist; the
  # source-built jcl-over-slf4j stands in — the same API, and the jar lib/
  # actually provides at runtime (resolver's transport-apache excludes
  # commons-logging from this artifact for the same reason)
  compileDependencies = [
    commons-codec
    httpcore
    jcl-over-slf4j
  ];
})
