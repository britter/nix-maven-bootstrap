{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage {
  pname = "plexus-xml";
  version = "3.1.1";

  src = fetchFromGitHub {
    owner = "codehaus-plexus";
    repo = "plexus-xml";
    tag = "plexus-xml-3.1.1";
    hash = "sha256-yo9iXw5jV3baEXAvq+wnZZEto9OJ7Zo0af/Hk468C4Q=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "org.codehaus.plexus";

  meta.license = lib.licenses.asl20;

  manifest."Automatic-Module-Name" = "org.codehaus.plexus.util.xml";
}
