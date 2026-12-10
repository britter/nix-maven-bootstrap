{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage (finalAttrs: {
  pname = "plexus-interpolation";
  version = "1.30.1";

  src = fetchFromGitHub {
    owner = "codehaus-plexus";
    repo = "plexus-interpolation";
    tag = "plexus-interpolation-${finalAttrs.version}";
    hash = "sha256-KPkmg1Skgv8q+luDy4NPSeNB5299X0Wl9t1dCBplus0=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "org.codehaus.plexus";

  meta.license = lib.licenses.asl20;
})
