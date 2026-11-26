{
  fetchFromGitHub,
  buildJavaPackage,
}:
buildJavaPackage {
  pname = "plexus-utils";
  version = "3.6.4";

  src = fetchFromGitHub {
    owner = "codehaus-plexus";
    repo = "plexus-utils";
    tag = "plexus-utils-3.6.4";
    hash = "sha256-LXIVIH+yvFy2srcdKaOX9Lk0A5RxkUdkyT2UdDpihac=";
  };

  automaticModuleName = "org.codehaus.plexus.util";
}
