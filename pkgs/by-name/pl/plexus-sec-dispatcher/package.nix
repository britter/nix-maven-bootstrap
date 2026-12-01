{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  annotation-processor-hook,
  modello,
  maven-pom-hook,
  javax-inject,
  plexus-cipher,
  plexus-utils,
  sisu,
}:
buildJavaPackage (finalAttrs: {
  pname = "plexus-sec-dispatcher";
  version = "2.0";

  src = fetchFromGitHub {
    owner = "codehaus-plexus";
    repo = "plexus-sec-dispatcher";
    tag = "plexus-sec-dispatcher-${finalAttrs.version}";
    hash = "sha256-85qZQ/sVE6OTbiI4lWTqLfj9ibFN7Nebt1Ps2T37xRg=";
  };

  nativeBuildInputs = [
    annotation-processor-hook
    modello
    maven-pom-hook
  ];
  mavenGroupId = "org.codehaus.plexus";

  meta.license = lib.licenses.asl20;

  annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
  annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];

  # plexus-utils backs the modello-generated Xpp3 reader/writer
  # (org.codehaus.plexus.util.xml.pull)
  compileDependencies = [
    plexus-cipher
    plexus-utils
    javax-inject
    sisu.passthru.modules.sisu-inject
  ];

  modelloModels = [ "src/main/mdo/settings-security.mdo" ];
  modelloVersion = "1.0.0";
})
