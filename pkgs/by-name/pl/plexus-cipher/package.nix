{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  annotation-processor-hook,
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

  nativeBuildInputs = [
    annotation-processor-hook
    maven-pom-hook
  ];
  mavenGroupId = "org.codehaus.plexus";

  meta.license = lib.licenses.asl20;

  annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
  annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];

  # sisu-inject provides the org.eclipse.sisu.Typed annotation for the
  # component's DI wiring
  compileDependencies = [
    javax-inject
    sisu.passthru.modules.sisu-inject
  ];
})
