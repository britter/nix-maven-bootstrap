{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage {
  pname = "plexus-component-annotations";
  version = "2.2.0";

  src = fetchFromGitHub {
    owner = "codehaus-plexus";
    repo = "plexus-containers";
    tag = "plexus-containers-2.2.0";
    hash = "sha256-Q8Jdv1jWuxGAGsaxJbn2p2pOolf4goXPIROkkY4mR14=";
  };

  subdir = "plexus-component-annotations";

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "org.codehaus.plexus";

  meta.license = lib.licenses.asl20;
}
