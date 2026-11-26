{
  fetchFromGitHub,
  buildJavaPackage,
}:
buildJavaPackage (finalAttrs: {
  pname = "plexus-classworlds";
  version = "2.12.1";

  src = fetchFromGitHub {
    owner = "codehaus-plexus";
    repo = "plexus-classworlds";
    tag = "plexus-classworlds-${finalAttrs.version}";
    hash = "sha256-HRZydCK/ru/DEJTNFAWpso0eJGOrRJw1WMaGX/Pb3lE=";
  };

  automaticModuleName = "org.codehaus.plexus.classworlds";
})
