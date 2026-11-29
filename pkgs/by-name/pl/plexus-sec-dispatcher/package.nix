{
  fetchFromGitHub,
  buildJavaPackage,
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

  nativeBuildInputs = [ modello maven-pom-hook ];
  mavenGroupId = "org.codehaus.plexus";

  # provided-scope in the pom; plexus-utils also backs the modello-generated
  # Xpp3 reader/writer (org.codehaus.plexus.util.xml.pull)
  compileDependencies = [
    plexus-cipher
    plexus-utils
    javax-inject
    sisu.passthru.modules.sisu-inject
  ];

  # No Automatic-Module-Name in the manifest: the released jar carries none.

  # The SettingsSecurity model is generated: src/main/mdo/settings-security.mdo
  # via modello-maven-plugin 1.11, configuration <version>1.0.0</version>.
  # Goals inherited (java, xpp3-reader, xpp3-writer) = the hook default.
  modelloModels = [ "src/main/mdo/settings-security.mdo" ];
  modelloVersion = "1.0.0";
})
