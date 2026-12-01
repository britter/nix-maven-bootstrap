{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage (finalAttrs: {
  pname = "plexus-classworlds";
  version = "2.12.1";

  src = fetchFromGitHub {
    owner = "codehaus-plexus";
    repo = "plexus-classworlds";
    tag = "plexus-classworlds-${finalAttrs.version}";
    hash = "sha256-HRZydCK/ru/DEJTNFAWpso0eJGOrRJw1WMaGX/Pb3lE=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "org.codehaus.plexus";

  meta.license = lib.licenses.asl20;

  manifest."Automatic-Module-Name" = "org.codehaus.plexus.classworlds";
})
