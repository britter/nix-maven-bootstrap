{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage (finalAttrs: {
  pname = "plexus-utils";
  version = "3.7.0";

  src = fetchFromGitHub {
    owner = "codehaus-plexus";
    repo = "plexus-utils";
    tag = "plexus-utils-${finalAttrs.version}";
    hash = "sha256-4xRREimZCDDh7dWvfjdAKgTXvpEbAsr+nf+ySDgfCWw=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "org.codehaus.plexus";

  meta.license = lib.licenses.asl20;

  manifest."Automatic-Module-Name" = "org.codehaus.plexus.util";
})
