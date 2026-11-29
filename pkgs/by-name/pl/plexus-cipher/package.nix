{
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
  javax-inject,
  sisu,
}:
buildJavaPackage (finalAttrs: {
  pname = "plexus-cipher";
  version = "2.0";

  src = fetchFromGitHub {
    owner = "codehaus-plexus";
    repo = "plexus-cipher";
    tag = "plexus-cipher-${finalAttrs.version}";
    hash = "sha256-UamirLHchgpHcV/5N2edb9rf10TUHSCIRBYkUHW70QU=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "org.codehaus.plexus";

  # provided-scope in the pom: javax.inject plus the org.eclipse.sisu.Typed
  # annotation for the component's DI wiring (lives in sisu-inject)
  compileDependencies = [
    javax-inject
    sisu.passthru.modules.sisu-inject
  ];
})
