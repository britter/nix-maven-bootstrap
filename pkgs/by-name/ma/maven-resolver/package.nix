# The Apache Maven Resolver reactor: module jars under passthru.modules.
# maven's maven-resolver-provider consumes api/spi/util/impl/connector-basic/
# transport-file/transport-apache at compile scope.
{
  stdenvNoCC,
  fetchFromGitHub,
  fetchMavenArtifact,
  buildJavaPackage,
  annotation-processor-hook,
  maven-pom-hook,
  commons-codec,
  gson,
  httpcore,
  javax-inject,
  jcl-over-slf4j,
  plexus-classworlds,
  plexus-utils,
  slf4j-api,
  sisu,
  wagon-provider-api,
}:
let
  httpclient = fetchMavenArtifact {
    groupId = "org.apache.httpcomponents";
    artifactId = "httpclient";
    version = "4.5.14";
    hash = "sha256-yLx+HFGm1M5y9A0uu6vxxLaL/nbnMhBLBDgbSTR46dY=";
  };
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "maven-resolver";
  version = "2.0.26";

  src = fetchFromGitHub {
    owner = "apache";
    repo = "maven-resolver";
    tag = "maven-resolver-${finalAttrs.version}";
    hash = "sha256-FJfuad1+Cm/zDfa8ys7Jv7cO6/HEeb4+rtrjjOjaBnA=";
  };

  dontUnpack = true;
  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    ln -s ${finalAttrs.src} $out/src
  '';

  passthru.modules = {
    maven-resolver-api = buildJavaPackage {
      pname = "maven-resolver-api";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-resolver-api";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven.resolver";
    };

    maven-resolver-spi = buildJavaPackage {
      pname = "maven-resolver-spi";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-resolver-spi";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven.resolver";
      compileDependencies = [
        finalAttrs.passthru.modules.maven-resolver-api
        slf4j-api
        gson
      ];
    };

    maven-resolver-util = buildJavaPackage {
      pname = "maven-resolver-util";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-resolver-util";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven.resolver";
      compileDependencies = [ finalAttrs.passthru.modules.maven-resolver-api ];
    };

    maven-resolver-named-locks = buildJavaPackage {
      pname = "maven-resolver-named-locks";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-resolver-named-locks";
      compileDependencies = [
        slf4j-api
      ];
      compileOnlyDependencies = [
        javax-inject
      ];
      nativeBuildInputs = [
        annotation-processor-hook
        maven-pom-hook
      ];
      mavenGroupId = "org.apache.maven.resolver";
      annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      # the processor rides -processorpath only: named-locks has no sisu dep
      # in its pom, yet upstream's jar carries a component index
      annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];
    };

    maven-resolver-impl = buildJavaPackage {
      pname = "maven-resolver-impl";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-resolver-impl";
      compileDependencies = [
        finalAttrs.passthru.modules.maven-resolver-api
        finalAttrs.passthru.modules.maven-resolver-spi
        finalAttrs.passthru.modules.maven-resolver-named-locks
        finalAttrs.passthru.modules.maven-resolver-util
        slf4j-api
      ];
      compileOnlyDependencies = [
        javax-inject
        sisu.passthru.modules.sisu-inject
      ];
      nativeBuildInputs = [
        annotation-processor-hook
        maven-pom-hook
      ];
      mavenGroupId = "org.apache.maven.resolver";
      annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];
    };

    maven-resolver-connector-basic = buildJavaPackage {
      pname = "maven-resolver-connector-basic";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-resolver-connector-basic";
      compileDependencies = [
        finalAttrs.passthru.modules.maven-resolver-api
        finalAttrs.passthru.modules.maven-resolver-spi
        finalAttrs.passthru.modules.maven-resolver-util
        slf4j-api
      ];
      compileOnlyDependencies = [
        javax-inject
      ];
      nativeBuildInputs = [
        annotation-processor-hook
        maven-pom-hook
      ];
      mavenGroupId = "org.apache.maven.resolver";
      annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];
    };

    maven-resolver-transport-file = buildJavaPackage {
      pname = "maven-resolver-transport-file";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-resolver-transport-file";
      compileDependencies = [
        finalAttrs.passthru.modules.maven-resolver-api
        finalAttrs.passthru.modules.maven-resolver-spi
      ];
      compileOnlyDependencies = [
        javax-inject
      ];
      nativeBuildInputs = [
        annotation-processor-hook
        maven-pom-hook
      ];
      mavenGroupId = "org.apache.maven.resolver";
      annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];
    };

    maven-resolver-transport-apache = buildJavaPackage {
      pname = "maven-resolver-transport-apache";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-resolver-transport-apache";
      # commons-logging is excluded from httpclient in the pom (jcl-over-slf4j
      # replaces it at runtime)
      compileDependencies = [
        finalAttrs.passthru.modules.maven-resolver-api
        finalAttrs.passthru.modules.maven-resolver-spi
        finalAttrs.passthru.modules.maven-resolver-util
        httpclient
        httpcore
        commons-codec
        slf4j-api
      ];
      runtimeDependencies = [ jcl-over-slf4j ];
      compileOnlyDependencies = [
        javax-inject
      ];
      nativeBuildInputs = [
        annotation-processor-hook
        maven-pom-hook
      ];
      mavenGroupId = "org.apache.maven.resolver";
      annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];
    };

    maven-resolver-transport-wagon = buildJavaPackage {
      pname = "maven-resolver-transport-wagon";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-resolver-transport-wagon";
      compileDependencies = [
        finalAttrs.passthru.modules.maven-resolver-api
        finalAttrs.passthru.modules.maven-resolver-spi
        finalAttrs.passthru.modules.maven-resolver-util
        wagon-provider-api
        slf4j-api
      ];
      # optional in the pom (non-propagating); sisu-plexus supplies the
      # org.codehaus.plexus containers classes its source tree vendors
      compileOnlyDependencies = [
        javax-inject
        plexus-classworlds
        plexus-utils
        sisu.passthru.modules.sisu-plexus
      ];
      nativeBuildInputs = [
        annotation-processor-hook
        maven-pom-hook
      ];
      mavenGroupId = "org.apache.maven.resolver";
      annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];
    };
  };

  meta = {
    description = "Apache Maven Resolver project; module jars under passthru.modules";
  };
})
