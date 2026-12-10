# The Apache Maven Resolver reactor: module jars under passthru.modules.
# maven's maven-resolver-provider consumes api/spi/util/impl/connector-basic/
# transport-file/transport-apache at compile scope.
{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
  commons-codec,
  gson,
  httpclient,
  httpcore,
  javax-inject,
  plexus-classworlds,
  plexus-utils,
  slf4j-api,
  sisu,
  wagon-provider-api,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "maven-resolver";
  version = "2.0.27";

  src = fetchFromGitHub {
    owner = "apache";
    repo = "maven-resolver";
    tag = "maven-resolver-${finalAttrs.version}";
    hash = "sha256-069GkY1mXEP+l4d3QDccRGhc/cpbUeXDyx7uz7VD9S8=";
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
      inherit (finalAttrs) version;
      inherit (finalAttrs) src;
      sourceRoot = "${finalAttrs.src.name}/maven-resolver-api";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven.resolver";
      meta.license = lib.licenses.asl20;
    };

    maven-resolver-spi = buildJavaPackage {
      pname = "maven-resolver-spi";
      inherit (finalAttrs) version;
      inherit (finalAttrs) src;
      sourceRoot = "${finalAttrs.src.name}/maven-resolver-spi";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven.resolver";
      meta.license = lib.licenses.asl20;
      compileDependencies = [
        finalAttrs.passthru.modules.maven-resolver-api
        slf4j-api
        gson
      ];
    };

    maven-resolver-util = buildJavaPackage {
      pname = "maven-resolver-util";
      inherit (finalAttrs) version;
      inherit (finalAttrs) src;
      sourceRoot = "${finalAttrs.src.name}/maven-resolver-util";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven.resolver";
      meta.license = lib.licenses.asl20;
      compileDependencies = [ finalAttrs.passthru.modules.maven-resolver-api ];
    };

    maven-resolver-named-locks = buildJavaPackage {
      pname = "maven-resolver-named-locks";
      inherit (finalAttrs) version;
      inherit (finalAttrs) src;
      sourceRoot = "${finalAttrs.src.name}/maven-resolver-named-locks";
      compileDependencies = [
        slf4j-api
      ];
      compileOnlyDependencies = [
        javax-inject
      ];
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven.resolver";
      meta.license = lib.licenses.asl20;
      annotationProcessors = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      # the processor rides -processorpath only: named-locks has no sisu dep
      # in its pom, yet upstream's jar carries a component index
      annotationProcessorDependencies = [ sisu.passthru.modules.sisu-inject ];
    };

    maven-resolver-impl = buildJavaPackage {
      pname = "maven-resolver-impl";
      inherit (finalAttrs) version;
      inherit (finalAttrs) src;
      sourceRoot = "${finalAttrs.src.name}/maven-resolver-impl";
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
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven.resolver";
      meta.license = lib.licenses.asl20;
      annotationProcessors = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorDependencies = [ sisu.passthru.modules.sisu-inject ];
    };

    maven-resolver-connector-basic = buildJavaPackage {
      pname = "maven-resolver-connector-basic";
      inherit (finalAttrs) version;
      inherit (finalAttrs) src;
      sourceRoot = "${finalAttrs.src.name}/maven-resolver-connector-basic";
      compileDependencies = [
        finalAttrs.passthru.modules.maven-resolver-api
        finalAttrs.passthru.modules.maven-resolver-spi
        finalAttrs.passthru.modules.maven-resolver-util
        slf4j-api
      ];
      compileOnlyDependencies = [
        javax-inject
      ];
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven.resolver";
      meta.license = lib.licenses.asl20;
      annotationProcessors = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorDependencies = [ sisu.passthru.modules.sisu-inject ];
    };

    maven-resolver-transport-file = buildJavaPackage {
      pname = "maven-resolver-transport-file";
      inherit (finalAttrs) version;
      inherit (finalAttrs) src;
      sourceRoot = "${finalAttrs.src.name}/maven-resolver-transport-file";
      compileDependencies = [
        finalAttrs.passthru.modules.maven-resolver-api
        finalAttrs.passthru.modules.maven-resolver-spi
      ];
      compileOnlyDependencies = [
        javax-inject
      ];
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven.resolver";
      meta.license = lib.licenses.asl20;
      annotationProcessors = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorDependencies = [ sisu.passthru.modules.sisu-inject ];
    };

    maven-resolver-transport-apache = buildJavaPackage {
      pname = "maven-resolver-transport-apache";
      inherit (finalAttrs) version;
      inherit (finalAttrs) src;
      sourceRoot = "${finalAttrs.src.name}/maven-resolver-transport-apache";
      # the pom excludes commons-logging from httpclient; with no exclusion
      # channel it stays on the compile classpath via httpclient's closure
      # (which is also how it reaches the distribution's lib/)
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
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven.resolver";
      meta.license = lib.licenses.asl20;
      annotationProcessors = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorDependencies = [ sisu.passthru.modules.sisu-inject ];
    };

    maven-resolver-transport-wagon = buildJavaPackage {
      pname = "maven-resolver-transport-wagon";
      inherit (finalAttrs) version;
      inherit (finalAttrs) src;
      sourceRoot = "${finalAttrs.src.name}/maven-resolver-transport-wagon";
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
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven.resolver";
      meta.license = lib.licenses.asl20;
      annotationProcessors = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorDependencies = [ sisu.passthru.modules.sisu-inject ];
    };
  };

  meta = {
    description = "Apache Maven Resolver project; module jars under passthru.modules";
    license = lib.licenses.asl20;
  };
})
