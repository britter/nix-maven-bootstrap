{
  stdenvNoCC,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "slf4j";
  version = "2.0.20";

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

    # not a classpath dependency of anything: maven's slf4j-provider compiles
    # its same-package subclasses against this jar and merges the classes
    # into its own jar (the dist ships no separate slf4j-simple)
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
