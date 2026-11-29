# The Apache Maven Resolver project (github.com/apache/maven-resolver).
#
# Like pkgs/by-name/ma/maven, this is a multi-module reactor modeled as one project
# derivation with the module jars under passthru.modules. The main output is
# a placeholder until it becomes meaningful; the dist assembly will collect
# the modules, and maven's own maven-resolver-provider module consumes
# api/spi/util/impl/connector-basic/transport-file/transport-apache at
# compile scope.
#
# Modules NOT built here: transport-wagon (needs the separate wagon project),
# supplier-mvn3 (nothing in maven's reactor consumes it — maven's own
# maven-resolver-provider replaces it), and the hazelcast/redisson/jetty/
# minio/jdk extras (not in the dist).
#
# Third-party pins are from resolver's root pom and the transport-apache pom;
# none of the released resolver jars carry an Automatic-Module-Name.
{
  stdenvNoCC,
  fetchFromGitHub,
  fetchMavenArtifact,
  buildJavaPackage,
  annotation-processor-hook,
  maven-pom-hook,
  javax-inject,
  slf4j-api,
  sisu,
}:
let
  # Third-party compile-time jars, pinned by resolver's poms
  gson = fetchMavenArtifact {
    groupId = "com.google.code.gson";
    artifactId = "gson";
    version = "2.15.0";
    hash = "sha256-ltPdhD3CkR3gHNq81QBky56GA1MQKgp4yW/YM9OW/H0=";
  };
  httpclient = fetchMavenArtifact {
    groupId = "org.apache.httpcomponents";
    artifactId = "httpclient";
    version = "4.5.14";
    hash = "sha256-yLx+HFGm1M5y9A0uu6vxxLaL/nbnMhBLBDgbSTR46dY=";
  };
  httpcore = fetchMavenArtifact {
    groupId = "org.apache.httpcomponents";
    artifactId = "httpcore";
    version = "4.4.16";
    hash = "sha256-bJs90UKgncRo4jrTmq1vdaDyuFElEERp8CblKkdORk8=";
  };
  commons-codec = fetchMavenArtifact {
    groupId = "commons-codec";
    artifactId = "commons-codec";
    version = "1.23.0";
    hash = "sha256-R1BKPOcdc6GwrwdnVUa42MWvh/gu8StjgfnrPBfdWls=";
  };
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "maven-resolver";
  version = "2.0.26";

  # The monorepo source is shared by all modules; fetchFromGitHub is
  # content-addressed, so every module unpacks the same store path.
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
      # javax.inject is provided scope in the pom — compile-only here
      compileDependencies = [
        slf4j-api
      ];
      compileOnlyDependencies = [
        javax-inject
      ];
      nativeBuildInputs = [ annotation-processor-hook maven-pom-hook ];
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
      # javax.inject and org.eclipse.sisu.inject are provided scope in the
      # pom — compile-only here (sisu-inject's classes stay absent from the
      # dist's resolver entries; maven's own graph ships both jars)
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
      nativeBuildInputs = [ annotation-processor-hook maven-pom-hook ];
      mavenGroupId = "org.apache.maven.resolver";
      annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];
    };

    maven-resolver-connector-basic = buildJavaPackage {
      pname = "maven-resolver-connector-basic";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-resolver-connector-basic";
      # javax.inject is provided scope in the pom — compile-only here
      compileDependencies = [
        finalAttrs.passthru.modules.maven-resolver-api
        finalAttrs.passthru.modules.maven-resolver-spi
        finalAttrs.passthru.modules.maven-resolver-util
        slf4j-api
      ];
      compileOnlyDependencies = [
        javax-inject
      ];
      nativeBuildInputs = [ annotation-processor-hook maven-pom-hook ];
      mavenGroupId = "org.apache.maven.resolver";
      annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];
    };

    maven-resolver-transport-file = buildJavaPackage {
      pname = "maven-resolver-transport-file";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-resolver-transport-file";
      # javax.inject is provided scope in the pom — compile-only here
      compileDependencies = [
        finalAttrs.passthru.modules.maven-resolver-api
        finalAttrs.passthru.modules.maven-resolver-spi
      ];
      compileOnlyDependencies = [
        javax-inject
      ];
      nativeBuildInputs = [ annotation-processor-hook maven-pom-hook ];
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
      # replaces it at runtime); javax.inject is provided scope — compile-only
      compileDependencies = [
        finalAttrs.passthru.modules.maven-resolver-api
        finalAttrs.passthru.modules.maven-resolver-spi
        finalAttrs.passthru.modules.maven-resolver-util
        httpclient
        httpcore
        commons-codec
        slf4j-api
      ];
      compileOnlyDependencies = [
        javax-inject
      ];
      nativeBuildInputs = [ annotation-processor-hook maven-pom-hook ];
      mavenGroupId = "org.apache.maven.resolver";
      annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];
    };
  };

  meta = {
    description = "Apache Maven Resolver project; module jars under passthru.modules";
  };
})
