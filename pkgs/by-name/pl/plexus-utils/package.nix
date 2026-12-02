{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage (finalAttrs: {
  pname = "plexus-utils";
  version = "3.6.4";

  src = fetchFromGitHub {
    owner = "codehaus-plexus";
    repo = "plexus-utils";
    tag = "plexus-utils-${finalAttrs.version}";
    hash = "sha256-LXIVIH+yvFy2srcdKaOX9Lk0A5RxkUdkyT2UdDpihac=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "org.codehaus.plexus";

  meta.license = lib.licenses.asl20;

  manifest."Automatic-Module-Name" = "org.codehaus.plexus.util";
})
