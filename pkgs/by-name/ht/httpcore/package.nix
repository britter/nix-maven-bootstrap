{
  lib,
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

  sourceRoot = "${finalAttrs.src.name}/httpcore";

  nativeBuildInputs = [
    maven-pom-hook
    filter-resources-hook
  ];
  mavenGroupId = "org.apache.httpcomponents";

  meta.license = lib.licenses.asl20;

  manifest."Automatic-Module-Name" = "org.apache.httpcomponents.httpcore";

  # version.properties carries ${pom.version} (filtered upstream) and
  # ${mvn.timestamp} — upstream ships the latter unfiltered, which is inert
  # and therefore reproducible, so no pin is needed for it
  resourceFilterVars."pom.version" = finalAttrs.version;

  # src/main/java-deprecated is upstream's second compile source root
  # (build-helper add-source); its classes ship in the released jar.
  # Phases run inside sourceRoot, so the path is relative to it
  preBuild = ''
    mkdir -p build/generated-sources
    cp -r src/main/java-deprecated/. build/generated-sources/
  '';
})
