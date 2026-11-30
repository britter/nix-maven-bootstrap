{
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
  filter-resources-hook,
}:
buildJavaPackage (finalAttrs: {
  pname = "httpcore";
  version = "4.4.16";

  src = fetchFromGitHub {
    owner = "apache";
    repo = "httpcomponents-core";
    tag = "rel/v${finalAttrs.version}";
    hash = "sha256-2Fk8UnvEJDI95AV/92N3Jzg6MMHZdyRHQXsbpRq+Td4=";
  };

  subdir = "httpcore";

  nativeBuildInputs = [ maven-pom-hook filter-resources-hook ];
  mavenGroupId = "org.apache.httpcomponents";

  manifest."Automatic-Module-Name" = "org.apache.httpcomponents.httpcore";

  resourceFilterVars = {
    "pom.version" = finalAttrs.version;
    # mvn.timestamp is upstream's release-build timestamp, pinned so the
    # jar stays reproducible.
    "mvn.timestamp" = "19800101.000000";
  };

  # src/main/java-deprecated is upstream's second compile source root
  # (build-helper add-source); its classes ship in the released jar.
  preBuild = ''
    mkdir -p build/generated-sources
    cp -r httpcore/src/main/java-deprecated/. build/generated-sources/
  '';
})
