# The SLF4J project (github.com/qos-ch/slf4j), 2.0.20.
#
# slf4j-api is the logging facade compiled against by maven and
# maven-resolver (maven's tag pins 2.0.20); jcl-over-slf4j follows later
# (the dist ships both).
#
# slf4j-api has zero compile dependencies. The 2.0.x series ships a
# multi-release module-info under src/main/java9, which the builder skips.
{
  stdenvNoCC,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "slf4j";
  version = "2.0.20";

  # The monorepo source is shared by all modules; fetchFromGitHub is
  # content-addressed, so every module unpacks the same store path.
  src = fetchFromGitHub {
    owner = "qos-ch";
    repo = "slf4j";
    tag = "v_2.0.20";
    hash = "sha256-+6K9qkZwCsBIZ1vyAl+Ai+bSZLP1a/GMklPNBBZBkuw=";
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
      version = "2.0.20";
      src = finalAttrs.src;
      subdir = "slf4j-api";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.slf4j";
    };

    # slf4j-simple is not a classpath dependency of anything: maven's
    # slf4j-provider compiles its same-package subclasses against this jar
    # and merges the classes into its own jar (the maven dist ships no
    # separate slf4j-simple). The released jar carries an OSGi manifest
    # without Automatic-Module-Name; src/main/java9 holds only a module
    # descriptor, which the builder skips.
    slf4j-simple = buildJavaPackage {
      pname = "slf4j-simple";
      version = "2.0.20";
      src = finalAttrs.src;
      subdir = "slf4j-simple";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.slf4j";
      compileDependencies = [ finalAttrs.passthru.modules.slf4j-api ];
    };
  };

  meta = {
    description = "SLF4J project; module jars under passthru.modules";
  };
})
