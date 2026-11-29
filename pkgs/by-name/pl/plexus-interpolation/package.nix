{
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage (finalAttrs: {
  pname = "plexus-interpolation";
  version = "1.30.0";

  src = fetchFromGitHub {
    owner = "codehaus-plexus";
    repo = "plexus-interpolation";
    tag = "plexus-interpolation-${finalAttrs.version}";
    hash = "sha256-cifuG0ViDMMA31kIADJ1bkg77x+tVwVbgPZdFGwQalY=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "org.codehaus.plexus";

  # No deps: pure string-interpolation over the JDK. No Automatic-Module-Name
  # in the manifest: the released jar carries none.
})
