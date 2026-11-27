# The Apache Maven project (github.com/apache/maven).
#
# Maven is a multi-module reactor: one repository produces many jars. This
# derivation represents the project itself and carries the module jars under
# passthru.modules. Because the project derivation is built with finalAttrs,
# modules cross-reference jars of the same project through
# finalAttrs.passthru.modules, e.g. for a future module:
#
#   passthru.modules = {
#     maven-model = buildJavaPackage { ... };
#     maven-settings = buildJavaPackage {
#       ...
#       deps = [ plexus-utils finalAttrs.passthru.modules.maven-model ];
#     };
#   };
#
# The main output is a placeholder until all modules build and this becomes
# the distribution assembly.
{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  fetchMavenArtifact,
  buildJavaPackage,
  asm,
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
  process-resources-hook,
}:
let
  # Third-party compile-time jars, pinned by maven's root pom.
  #
  # guice uses the "classes" classifier in the pom: guice's own classes
  # without the bundled javax.inject/aopalliance (the dist ships exactly this
  # jar as guice-5.1.0-classes.jar). Its runtime-graph companions guava and
  # failureaccess are compile scope in core's pom even though core's sources
  # import neither.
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
  failureaccess = fetchMavenArtifact {
    groupId = "com.google.guava";
    artifactId = "failureaccess";
    version = "1.0.3";
    hash = "sha256-y/w5BrGbj1XdfP1t/gqkUy6DQlDX8IC9jSEaPiRrWcs=";
  };
  plexus-component-annotations = fetchMavenArtifact {
    groupId = "org.codehaus.plexus";
    artifactId = "plexus-component-annotations";
    version = "2.2.0";
    hash = "sha256-UO25PHN4bmKCK0/hM24iiA/fFHGRNzz1yRE3DhZ0j88=";
  };
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "maven";
  version = "3.10.2";

  # The monorepo source is shared by all modules; fetchFromGitHub is
  # content-addressed, so every module unpacks the same store path.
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

    # The monorepo source, until this becomes the real distribution assembly
    ln -s ${finalAttrs.src} $out/src

    # Module jars: referencing finalAttrs.passthru.modules here makes this
    # derivation depend on every module — the same dependency edge the future
    # distribution assembly will keep using.
    ${lib.concatStringsSep "\n" (
      lib.mapAttrsToList (
        name: module: "ln -s ${module}/share/java/*.jar $out/lib/"
      ) finalAttrs.passthru.modules
    )}
  '';

  passthru.modules = {
    maven-model = buildJavaPackage (moduleFinalAttrs: {
      pname = "maven-model";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = moduleFinalAttrs.pname;
      nativeBuildInputs = [ modello maven-pom-hook ];
      mavenGroupId = "org.apache.maven";
      deps = [ plexus-utils ];
      # Automatic-Module-Name values are the real ones from the dist jars'
      # manifests (org.apache.maven.v3.<simple-name>, not derivable from the
      # artifactId — e.g. maven-builder-support is just "v3.builder")
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.model";
      modelloModels = [ "${moduleFinalAttrs.pname}/src/main/mdo/maven.mdo" ];
      modelloTypes = [
        "java"
        "xpp3-reader"
        "xpp3-extended-reader"
        "xpp3-writer"
        "xpp3-extended-writer"
      ];
      # Model version from maven-model/pom.xml's modello-maven-plugin configuration
      modelloVersion = "4.0.0";
    });

    maven-settings = buildJavaPackage (moduleFinalAttrs: {
      pname = "maven-settings";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = moduleFinalAttrs.pname;
      nativeBuildInputs = [ modello maven-pom-hook ];
      mavenGroupId = "org.apache.maven";
      deps = [ plexus-utils ];
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.settings";
      modelloModels = [ "${moduleFinalAttrs.pname}/src/main/mdo/settings.mdo" ];
      # Goals inherited from the root pom's pluginManagement (java,
      # xpp3-reader, xpp3-writer) = the hook default, so modelloTypes is unset
      # Model version from maven-settings/pom.xml's modello-maven-plugin configuration
      modelloVersion = "1.3.0";
      # <pluralExceptions><aliases>alias</aliases></pluralExceptions> — makes
      # the generated Server class expose addAlias, not addAliasesItem
      modelloPluralExceptions = [ "aliases=alias" ];
    });

    maven-repository-metadata = buildJavaPackage (moduleFinalAttrs: {
      pname = "maven-repository-metadata";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = moduleFinalAttrs.pname;
      # maven-resolver-api is test-scope in this module's pom, so the compile
      # classpath needs no resolver jar
      deps = [ plexus-utils ];
      nativeBuildInputs = [ modello maven-pom-hook ];
      mavenGroupId = "org.apache.maven";
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.repository.metadata";
      modelloModels = [ "${moduleFinalAttrs.pname}/src/main/mdo/metadata.mdo" ];
      # Goals inherited from the root pom's pluginManagement = the hook default
      # Model version from maven-repository-metadata/pom.xml's modello config
      modelloVersion = "1.1.0";
    });

    maven-plugin-api = buildJavaPackage (moduleFinalAttrs: {
      pname = "maven-plugin-api";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = moduleFinalAttrs.pname;
      # First cross-referenced module: its sibling jars come from the
      # project's passthru.modules
      deps = [
        finalAttrs.passthru.modules.maven-model
        finalAttrs.passthru.modules.maven-artifact
        plexus-utils
        sisu.passthru.modules.sisu-plexus
        plexus-classworlds
      ];
      nativeBuildInputs = [ modello maven-pom-hook ];
      mavenGroupId = "org.apache.maven";
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.plugin";
      # Only lifecycle.mdo generates code (java/xpp3-reader/xpp3-writer
      # inherited from the root pom); plugin.mdo feeds pre-site xdoc docs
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
      deps = [ plexus-utils ];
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
      # junit-jupiter-api is test scope in this module's pom
      deps = [
        finalAttrs.passthru.modules.maven-settings
        finalAttrs.passthru.modules.maven-builder-support
        plexus-utils
        plexus-interpolation
        plexus-sec-dispatcher
        javax-inject
      ];
      nativeBuildInputs = [ annotation-processor-hook maven-pom-hook ];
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
      # Compile scope in the module's pom: built maven siblings, built
      # plexus-interpolation and sisu-inject, plus asm and slf4j-api.
      # guice/guava/failureaccess/sisu-plexus are TEST scope here, and
      # profiles.mdo is NOT processed by modello (the module's pom declares
      # no modello execution and the real jar has no generated classes).
      # The real jar also carries META-INF/sisu/javax.inject.Named (sisu-
      # maven-plugin); we skip that index — sisu falls back to classpath
      # scanning at runtime.
      deps = [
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
      nativeBuildInputs = [ annotation-processor-hook maven-pom-hook ];
      mavenGroupId = "org.apache.maven";
      annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];
    };

    maven-resolver-provider = buildJavaPackage {
      pname = "maven-resolver-provider";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-resolver-provider";
      # Compile scope in the pom: built siblings plus the resolver modules
      # from pkgs/maven-resolver. guice (optional, classifier "classes"),
      # guava and failureaccess are runtime-graph declarations — provider's
      # sources import none of them; jcl-over-slf4j is runtime too.
      # slf4j-api comes transitively via maven-resolver-spi, maven-artifact
      # via maven-model-builder, maven-builder-support via model-builder's
      # ModelSource signatures, resolver-named-locks via resolver-impl — in
      # maven's graph those are transitive; here they're explicit.
      deps = [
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
      nativeBuildInputs = [ annotation-processor-hook maven-pom-hook ];
      mavenGroupId = "org.apache.maven";
      annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorJars = [ sisu.passthru.modules.sisu-inject ];
    };

    maven-core = buildJavaPackage {
      pname = "maven-core";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-core";
      # Compile scope in the pom: every built maven sibling, the built
      # resolver modules, built sisu/plexus jars, built asm — plus the
      # guice family (guice with "classes" classifier, guava, failureaccess)
      # and plexus-component-annotations, all fetched. commons-jxpath and
      # commons-io are test scope in the pom. The real jar also carries
      # META-INF/sisu/javax.inject.Named (sisu-maven-plugin), which we skip.
      # toolchains.mdo generates the toolchain model classes (model version
      # 1.1.0, default goals); extension.mdo is pre-site xdoc docs only.
      nativeBuildInputs = [
        modello
        annotation-processor-hook
        maven-pom-hook
        process-resources-hook
      ];
      mavenGroupId = "org.apache.maven";
      # The module's build.properties (src/main/resources/org/apache/maven/
      # messages/) carries raw ${...} placeholders, filtered upstream by the
      # buildnumber plugin + root-pom properties. CLIReportingUtils
      # (maven-embedder) reads it for the `mvn -version` banner and reduce()
      # nulls ${...} values, so filtering is user-visible. buildNumber uses
      # upstream's own revisionOnScmFailure sentinel: a tarball build has no
      # SCM.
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
      deps = [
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
        guava
        failureaccess
        javax-inject
        plexus-utils
        plexus-classworlds
        plexus-interpolation
        plexus-cipher
        plexus-sec-dispatcher
        plexus-component-annotations
        slf4j-api
      ];
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.core";
    };

    maven-compat = buildJavaPackage (moduleFinalAttrs: {
      pname = "maven-compat";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = moduleFinalAttrs.pname;
      # Compile scope in the pom: built maven siblings, three resolver
      # modules, plexus-utils/interpolation, sisu-plexus (whose jar also
      # ships the org.codehaus.plexus container classes the sources import:
      # PlexusContainer, Context, plexus.logging.*) and the fetched
      # plexus-component-annotations; wagon-provider-api is the one dep
      # that had to be built first (pkgs/wagon-provider-api).
      deps = [
        finalAttrs.passthru.modules.maven-model
        finalAttrs.passthru.modules.maven-model-builder
        finalAttrs.passthru.modules.maven-settings
        finalAttrs.passthru.modules.maven-settings-builder
        finalAttrs.passthru.modules.maven-artifact
        finalAttrs.passthru.modules.maven-core
        finalAttrs.passthru.modules.maven-resolver-provider
        finalAttrs.passthru.modules.maven-repository-metadata
        # maven-builder-support is transitive in maven's graph (via
        # model-builder's ModelSource/Source signatures — UrlModelSource in
        # DefaultMavenProjectBuilder); here it's explicit.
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
      nativeBuildInputs = [ modello maven-pom-hook ];
      mavenGroupId = "org.apache.maven";
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.compat";
      # Models + version from maven-compat/pom.xml's modello-maven-plugin
      # configuration (goals inherited from the root pom = the hook default).
      # paramdoc.mdo generates the parameter-documentation expression model
      # whose XML resources ship under META-INF/maven/plugin-expressions/.
      modelloModels = [
        "${moduleFinalAttrs.pname}/src/main/mdo/profiles.mdo"
        "${moduleFinalAttrs.pname}/src/main/mdo/paramdoc.mdo"
      ];
      modelloVersion = "1.0.0";
      # The module's sisu-maven-plugin execution exists only for the TEST
      # class TestProjectBuilder (src/test) — the main sources carry no
      # javax.inject components, so no SisuIndexAPT6 run here. The real jar
      # also carries META-INF/plexus/components.xml (plexus-component-
      # metadata plugin) for the 34 legacy @Component classes; we skip that
      # index — the runtime container falls back to annotation scanning via
      # plexus-component-annotations.
    });

    maven-jline = buildJavaPackage {
      pname = "maven-jline";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-jline";
      # Compile scope in the pom: javax.inject and maven-core (MessageUtils
      # builds on maven-core's MessageBuilderFactory). org.eclipse.sisu.Priority
      # on JLineMessageBuilderFactory is transitive via maven-core in maven's
      # graph; here it's explicit. Despite the name there is no jline
      # dependency in this module — the org.fusesource.jansi sources are
      # vendored in-tree, so no jansi/jline jar is on the classpath.
      deps = [
        finalAttrs.passthru.modules.maven-core
        javax-inject
        sisu.passthru.modules.sisu-inject
      ];
      nativeBuildInputs = [ annotation-processor-hook maven-pom-hook ];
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
      # Compile scope in the pom: slf4j-api and maven-jline. slf4j-simple is
      # test scope there, but the module's own classes are same-package
      # subclasses of it (MavenSimpleLogger extends SimpleLogger and reads
      # its package-private LOG_LEVEL_* constants), so the source-built
      # slf4j-simple jar must be on the compile classpath. maven-core is
      # transitive via maven-jline (MessageUtils.builder() returns maven-core's
      # MessageBuilder); here it's explicit.
      deps = [
        slf4j-api
        slf4j-simple
        finalAttrs.passthru.modules.maven-jline
        finalAttrs.passthru.modules.maven-core
      ];
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven";
      manifest."Automatic-Module-Name" = "org.apache.maven.v3.slf4j.provider";
      # The dist ships no separate slf4j-simple jar: upstream recompiles
      # slf4j-simple's sources into this jar (dependency:unpack of the
      # sources jar + build-helper add-source). Equivalent here: merge the
      # source-built classes into build/classes before the jar is packed,
      # minus SimpleServiceProvider — excluded upstream as well, because
      # this jar registers its own MavenSimpleServiceProvider through
      # META-INF/services. Only the package's classes are merged, no
      # META-INF from the slf4j-simple jar. No sisu index either: the
      # provider registers via ServiceLoader, not javax.inject.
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
  };

  meta = {
    description = "Apache Maven project; module jars under passthru.modules";
  };
})
