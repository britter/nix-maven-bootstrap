# The Apache Maven reactor: one source tree, many jars. The project
# derivation is a placeholder carrying the module jars under
# passthru.modules; modules cross-reference siblings via
# finalAttrs.passthru.modules.
{
  lib,
  stdenvNoCC,
  classpathOrder,
  fetchFromGitHub,
  fetchMavenArtifact,
  buildJavaPackage,
  commons-cli,
  asm,
  failureaccess,
  jakarta-annotation-api,
  javax-inject,
  plexus-utils,
  plexus-classworlds,
  plexus-interpolation,
  plexus-cipher,
  plexus-sec-dispatcher,
  wagon-provider-api,
  modello,
  sisu,
  slf4j-api,
  slf4j-simple,
  maven-resolver,
  annotation-processor-hook,
  maven-pom-hook,
  filter-resources-hook,
}:
let
  # Third-party jars pinned by maven's root pom. guice is the pom's "classes"
  # classifier: guice's own classes without the bundled javax.inject/aopalliance.
  guice = fetchMavenArtifact {
    groupId = "com.google.inject";
    artifactId = "guice";
    version = "5.1.0";
    classifier = "classes";
    hash = "sha256-FCrUR14ZUk0v46yZWz98vJYvxyby7bnb3Mxh/qubK/k=";
  };
  guava = fetchMavenArtifact {
    groupId = "com.google.guava";
    artifactId = "guava";
    version = "33.8.0-jre";
    hash = "sha256-l7eew/LApjE6DC31HOGr34kH5lMYA0Z7ge/Kr5mzUWE=";
  };
  plexus-component-annotations = fetchMavenArtifact {
    groupId = "org.codehaus.plexus";
    artifactId = "plexus-component-annotations";
    version = "2.2.0";
    hash = "sha256-UO25PHN4bmKCK0/hM24iiA/fFHGRNzz1yRE3DhZ0j88=";
  };
  logback-classic = fetchMavenArtifact {
    groupId = "ch.qos.logback";
    artifactId = "logback-classic";
    version = "1.2.13";
    hash = "sha256-k3r7IguR2KOU14vv2/WHxxru0onVguKpHnKn2SFyNx0=";
  };
  logback-core = fetchMavenArtifact {
    groupId = "ch.qos.logback";
    artifactId = "logback-core";
    version = "1.2.13";
    hash = "sha256-B7FYb68iDAWCHQ8+2OLkF+IUyD9AZB926KkLE0wx/2s=";
  };
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "maven";
  version = "3.10.2";

  src = fetchFromGitHub {
    owner = "apache";
    repo = "maven";
    tag = "maven-${finalAttrs.version}";
    hash = "sha256-QpZeaZGQRsV1NNEOvARrc/kk4uHFBj6KBcwYXLQdYME=";
  };

  dontUnpack = true;
  dontBuild = true;

  installPhase = ''
    mkdir -p $out/lib

    # The shared monorepo source tree.
    ln -s ${finalAttrs.src} $out/src

    # Module jars plus their transitive runtime closures (runtimeClasspath
    # carries dep jars, not the roots themselves).
    ${lib.concatMapStringsSep "\n" (p: "ln -s ${p}/share/java/*.jar $out/lib/") (
      classpathOrder (
        lib.unique (
          lib.attrValues finalAttrs.passthru.modules
          ++ lib.concatMap (m: m.passthru.runtimeClasspath) (lib.attrValues finalAttrs.passthru.modules)
        )
      )
    )}
  '';

  passthru.modules = {
    maven-model = buildJavaPackage (moduleFinalAttrs: {
      pname = "maven-model";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = moduleFinalAttrs.pname;
      nativeBuildInputs = [
        modello
        maven-pom-hook
      ];
      mavenGroupId = "org.apache.maven";
      compileDependencies = [ plexus-utils ];
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.model";
      modelloModels = [ "${moduleFinalAttrs.pname}/src/main/mdo/maven.mdo" ];
      modelloTypes = [
        "java"
        "xpp3-reader"
        "xpp3-extended-reader"
        "xpp3-writer"
        "xpp3-extended-writer"
      ];
      modelloVersion = "4.0.0";
    });

    maven-settings = buildJavaPackage (moduleFinalAttrs: {
      pname = "maven-settings";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = moduleFinalAttrs.pname;
      nativeBuildInputs = [
        modello
        maven-pom-hook
      ];
      mavenGroupId = "org.apache.maven";
      compileDependencies = [ plexus-utils ];
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.settings";
      modelloModels = [ "${moduleFinalAttrs.pname}/src/main/mdo/settings.mdo" ];
      modelloVersion = "1.3.0";
      # modello pluralExceptions: makes the generated Server class expose
      # addAlias, not addAliasesItem
      modelloPluralExceptions = [ "aliases=alias" ];
    });

    maven-repository-metadata = buildJavaPackage (moduleFinalAttrs: {
      pname = "maven-repository-metadata";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = moduleFinalAttrs.pname;
      compileDependencies = [ plexus-utils ];
      nativeBuildInputs = [
        modello
        maven-pom-hook
      ];
      mavenGroupId = "org.apache.maven";
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.repository.metadata";
      modelloModels = [ "${moduleFinalAttrs.pname}/src/main/mdo/metadata.mdo" ];
      modelloVersion = "1.1.0";
    });

    maven-plugin-api = buildJavaPackage (moduleFinalAttrs: {
      pname = "maven-plugin-api";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = moduleFinalAttrs.pname;
      compileDependencies = [
        finalAttrs.passthru.modules.maven-model
        finalAttrs.passthru.modules.maven-artifact
        plexus-utils
        sisu.passthru.modules.sisu-plexus
        plexus-classworlds
      ];
      nativeBuildInputs = [
        modello
        maven-pom-hook
      ];
      mavenGroupId = "org.apache.maven";
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.plugin";
      # only lifecycle.mdo generates code; plugin.mdo is pre-site docs only
      modelloModels = [ "${moduleFinalAttrs.pname}/src/main/mdo/lifecycle.mdo" ];
      modelloVersion = "1.0.0";
    });

    maven-artifact = buildJavaPackage {
      pname = "maven-artifact";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-artifact";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven";
      compileDependencies = [ plexus-utils ];
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.artifact";
    };

    maven-builder-support = buildJavaPackage {
      pname = "maven-builder-support";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-builder-support";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven";
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.builder";
    };

    maven-settings-builder = buildJavaPackage {
      pname = "maven-settings-builder";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-settings-builder";
      compileDependencies = [
        finalAttrs.passthru.modules.maven-settings
        finalAttrs.passthru.modules.maven-builder-support
        plexus-utils
        plexus-interpolation
        plexus-sec-dispatcher
        javax-inject
      ];
      nativeBuildInputs = [
        annotation-processor-hook
        maven-pom-hook
      ];
      mavenGroupId = "org.apache.maven";
      annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.settings.builder";
    };

    maven-model-builder = buildJavaPackage {
      pname = "maven-model-builder";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-model-builder";
      # guice/guava/failureaccess/sisu-plexus are test scope in the pom;
      # profiles.mdo is not modello-processed (no execution in the module pom)
      compileDependencies = [
        finalAttrs.passthru.modules.maven-model
        finalAttrs.passthru.modules.maven-artifact
        finalAttrs.passthru.modules.maven-builder-support
        plexus-utils
        plexus-interpolation
        javax-inject
        sisu.passthru.modules.sisu-inject
        asm
        slf4j-api
      ];
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.model.builder";
      nativeBuildInputs = [
        annotation-processor-hook
        maven-pom-hook
      ];
      mavenGroupId = "org.apache.maven";
      annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];
    };

    maven-resolver-provider = buildJavaPackage {
      pname = "maven-resolver-provider";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-resolver-provider";
      compileDependencies = [
        finalAttrs.passthru.modules.maven-model
        finalAttrs.passthru.modules.maven-model-builder
        finalAttrs.passthru.modules.maven-builder-support
        finalAttrs.passthru.modules.maven-artifact
        finalAttrs.passthru.modules.maven-repository-metadata
        maven-resolver.passthru.modules.maven-resolver-api
        maven-resolver.passthru.modules.maven-resolver-spi
        maven-resolver.passthru.modules.maven-resolver-util
        maven-resolver.passthru.modules.maven-resolver-named-locks
        maven-resolver.passthru.modules.maven-resolver-impl
        maven-resolver.passthru.modules.maven-resolver-connector-basic
        maven-resolver.passthru.modules.maven-resolver-transport-file
        maven-resolver.passthru.modules.maven-resolver-transport-apache
        plexus-utils
        javax-inject
        sisu.passthru.modules.sisu-inject
        slf4j-api
      ];
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.resolver.provider";
      nativeBuildInputs = [
        annotation-processor-hook
        maven-pom-hook
      ];
      mavenGroupId = "org.apache.maven";
      annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];
    };

    maven-core = buildJavaPackage {
      pname = "maven-core";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-core";
      # guava and failureaccess are compile scope in the pom but imported by
      # no source — guice's runtime companions, so runtimeDependencies.
      # toolchains.mdo generates code; extension.mdo is pre-site docs only.
      nativeBuildInputs = [
        modello
        annotation-processor-hook
        maven-pom-hook
        filter-resources-hook
      ];
      mavenGroupId = "org.apache.maven";
      # build.properties carries raw ${...} placeholders, filtered upstream by
      # the buildnumber plugin; NON_CANONICAL is upstream's revisionOnScmFailure
      # sentinel (no SCM in a tarball build). CLIReportingUtils reads the file
      # for the `mvn -version` banner, so filtering is user-visible.
      resourceFilterVars = {
        buildNumber = "NON_CANONICAL";
        "project.version" = finalAttrs.version;
        distributionId = "apache-maven";
        distributionShortName = "Maven";
        distributionName = "Apache Maven";
      };
      annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];
      modelloModels = [ "maven-core/src/main/mdo/toolchains.mdo" ];
      modelloVersion = "1.1.0";
      compileDependencies = [
        finalAttrs.passthru.modules.maven-model
        finalAttrs.passthru.modules.maven-settings
        finalAttrs.passthru.modules.maven-settings-builder
        finalAttrs.passthru.modules.maven-builder-support
        finalAttrs.passthru.modules.maven-repository-metadata
        finalAttrs.passthru.modules.maven-artifact
        finalAttrs.passthru.modules.maven-plugin-api
        finalAttrs.passthru.modules.maven-model-builder
        finalAttrs.passthru.modules.maven-resolver-provider
        maven-resolver.passthru.modules.maven-resolver-api
        maven-resolver.passthru.modules.maven-resolver-spi
        maven-resolver.passthru.modules.maven-resolver-util
        maven-resolver.passthru.modules.maven-resolver-impl
        sisu.passthru.modules.sisu-plexus
        sisu.passthru.modules.sisu-inject
        asm
        guice
        javax-inject
        plexus-utils
        plexus-classworlds
        plexus-interpolation
        plexus-cipher
        plexus-sec-dispatcher
        plexus-component-annotations
        slf4j-api
      ];
      runtimeDependencies = [
        guava
        failureaccess
      ];
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.core";
    };

    maven-compat = buildJavaPackage (moduleFinalAttrs: {
      pname = "maven-compat";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = moduleFinalAttrs.pname;
      compileDependencies = [
        finalAttrs.passthru.modules.maven-model
        finalAttrs.passthru.modules.maven-model-builder
        finalAttrs.passthru.modules.maven-settings
        finalAttrs.passthru.modules.maven-settings-builder
        finalAttrs.passthru.modules.maven-artifact
        finalAttrs.passthru.modules.maven-core
        finalAttrs.passthru.modules.maven-resolver-provider
        finalAttrs.passthru.modules.maven-repository-metadata
        finalAttrs.passthru.modules.maven-builder-support
        maven-resolver.passthru.modules.maven-resolver-api
        maven-resolver.passthru.modules.maven-resolver-util
        maven-resolver.passthru.modules.maven-resolver-impl
        plexus-utils
        plexus-interpolation
        sisu.passthru.modules.sisu-plexus
        plexus-component-annotations
        wagon-provider-api
      ];
      nativeBuildInputs = [
        modello
        maven-pom-hook
      ];
      mavenGroupId = "org.apache.maven";
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.compat";
      modelloModels = [
        "${moduleFinalAttrs.pname}/src/main/mdo/profiles.mdo"
        "${moduleFinalAttrs.pname}/src/main/mdo/paramdoc.mdo"
      ];
      modelloVersion = "1.0.0";
      # main sources carry no javax.inject components, so no SisuIndexAPT6
      # run here — the runtime container falls back to annotation scanning
    });

    maven-jline = buildJavaPackage {
      pname = "maven-jline";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-jline";
      # despite the name, no jline dependency: the org.fusesource.jansi
      # sources are vendored in-tree, so no jansi/jline jar on the classpath
      compileDependencies = [
        finalAttrs.passthru.modules.maven-core
        javax-inject
        sisu.passthru.modules.sisu-inject
      ];
      nativeBuildInputs = [
        annotation-processor-hook
        maven-pom-hook
      ];
      mavenGroupId = "org.apache.maven";
      annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.jline";
    };

    maven-slf4j-provider = buildJavaPackage (moduleFinalAttrs: {
      pname = "maven-slf4j-provider";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = moduleFinalAttrs.pname;
      # slf4j-simple is test scope in the pom, but MavenSimpleLogger extends
      # SimpleLogger and reads its package-private constants, so its jar must
      # be on the compile classpath — compile-only, because the classes are
      # merged into this jar below and the dist ships no separate slf4j-simple
      compileDependencies = [
        slf4j-api
        finalAttrs.passthru.modules.maven-jline
        finalAttrs.passthru.modules.maven-core
      ];
      compileOnlyDependencies = [
        slf4j-simple
      ];
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven";
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.slf4j.provider";
      # upstream recompiles slf4j-simple's sources into this jar; merge the
      # source-built classes minus SimpleServiceProvider, which this jar
      # replaces with its own MavenSimpleServiceProvider via META-INF/services
      postBuild = ''
        mkdir build/slf4j-simple
        (
          cd build/slf4j-simple &&
          jar -xf ${slf4j-simple}/share/java/slf4j-simple-2.0.20.jar
        )
        find build/slf4j-simple/org/slf4j/simple -name '*.class' \
          ! -name 'SimpleServiceProvider*' \
          -exec cp {} build/classes/org/slf4j/simple/ \;
      '';
    });

    maven-embedder = buildJavaPackage {
      pname = "maven-embedder";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-embedder";
      compileDependencies = [
        finalAttrs.passthru.modules.maven-settings
        finalAttrs.passthru.modules.maven-settings-builder
        finalAttrs.passthru.modules.maven-core
        finalAttrs.passthru.modules.maven-plugin-api
        finalAttrs.passthru.modules.maven-model
        finalAttrs.passthru.modules.maven-artifact
        finalAttrs.passthru.modules.maven-model-builder
        finalAttrs.passthru.modules.maven-builder-support
        maven-resolver.passthru.modules.maven-resolver-api
        maven-resolver.passthru.modules.maven-resolver-util
        finalAttrs.passthru.modules.maven-jline
        guice
        guava
        failureaccess
        javax-inject
        plexus-utils
        plexus-classworlds
        sisu.passthru.modules.sisu-plexus
        sisu.passthru.modules.sisu-inject
        plexus-sec-dispatcher
        plexus-cipher
        plexus-interpolation
        slf4j-api
        commons-cli
      ];
      # optional compile scope in the pom, and the sources reference them
      # (MavenSlf4jSimpleFriend, LogbackConfiguration); optional means
      # non-propagating — compileOnlyDependencies
      compileOnlyDependencies = [
        slf4j-simple
        logback-classic
        logback-core
      ];
      # jakarta.annotation-api is compile scope in the pom, but no source
      # imports it — sisu needs the annotations at runtime for component
      # scanning
      runtimeDependencies = [
        jakarta-annotation-api
      ];
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.embedder";
      nativeBuildInputs = [
        modello
        annotation-processor-hook
        maven-pom-hook
      ];
      mavenGroupId = "org.apache.maven";
      annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];
      modelloModels = [ "maven-embedder/src/main/mdo/core-extensions.mdo" ];
      modelloVersion = "1.1.0";
    };
  };

  meta = {
    description = "Apache Maven project; module jars under passthru.modules";
  };
})
