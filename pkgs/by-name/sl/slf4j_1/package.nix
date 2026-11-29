# The SLF4J project (github.com/qos-ch/slf4j), 1.7.36.
#
# slf4j-api is the logging facade compiled against by sisu (sisu 1.1.2
# pins 1.7.36); jcl-over-slf4j follows later (the dist ships both).
#
# slf4j-api has zero compile dependencies. The 1.7.36 jar carries an
# Automatic-Module-Name manifest attribute.
{
  stdenvNoCC,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "slf4j";
  version = "1.7.36";

  # The monorepo source is shared by all modules; fetchFromGitHub is
  # content-addressed, so every module unpacks the same store path.
  src = fetchFromGitHub {
    owner = "qos-ch";
    repo = "slf4j";
    tag = "v_1.7.36";
    hash = "sha256-A891wuusRHJJJHDTLqKgT6sRUFZQioAk1u1tpnbWbRY=";
  };

  dontUnpack = true;
  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    ln -s ${finalAttrs.src} $out/src
  '';

  passthru.modules = {
    slf4j-api = buildJavaPackage {
      pname = "slf4j-api";
      version = "1.7.36";
      src = finalAttrs.src;
      subdir = "slf4j-api";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.slf4j";
      manifest."Automatic-Module-Name" = "org.slf4j";
    };
  };

  meta = {
    description = "SLF4J project; module jars under passthru.modules";
  };
})
