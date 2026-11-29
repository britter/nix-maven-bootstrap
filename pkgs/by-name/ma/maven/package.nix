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
#       compileDependencies = [ plexus-utils finalAttrs.passthru.modules.maven-model ];
#     };
#   };
#
# The main output is a placeholder until all modules build and this becomes
# the distribution assembly.
{
  lib,
  stdenvNoCC,
  classpathOrder,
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
  filter-resources-hook,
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
  # Compile scope in maven-embedder's pom (upstream comment: "This is required
  # for classpath scanning of annotated components") — embedder's sources
  # import nothing from it; sisu's runtime component scanning needs the
  # annotation classes on the classpath.
  jakarta-annotation-api = fetchMavenArtifact {
    groupId = "jakarta.annotation";
    artifactId = "jakarta.annotation-api";
    version = "1.3.5";
    hash = "sha256-hfsD/AVM3078qO/ZtnEru0GOGrmCQcRTnIWFu8I+G4o=";
  };
  # Optional compile scope in maven-embedder's pom, but its sources reference
  # it: LogbackConfiguration casts to ch.qos.logback.classic.Level/Logger.
  logback-classic = fetchMavenArtifact {
    groupId = "ch.qos.logback";
    artifactId = "logback-classic";
    version = "1.2.13";
    hash = "sha256-k3r7IguR2KOU14vv2/WHxxru0onVguKpHnKn2SFyNx0=";
  };
  # Compile-scope transitive of logback-classic: classic.Logger implements
  # logback-core interfaces, so javac needs core on the classpath to resolve
  # members on the cast in LogbackConfiguration.
  logback-core = fetchMavenArtifact {
    groupId = "ch.qos.logback";
    artifactId = "logback-core";
    version = "1.2.13";
    hash = "sha256-B7FYb68iDAWCHQ8+2OLkF+IUyD9AZB926KkLE0wx/2s=";
  };
  # maven-embedder's CLI parsing (CLIManager, MavenCli); pinned as
  # commonsCliVersion in maven's root pom.
  commons-cli = fetchMavenArtifact {
    groupId = "commons-cli";
    artifactId = "commons-cli";
    version = "1.11.0";
    hash = "sha256-j3+GBdaOFb8y22HslOrG/a/FGxvb4eDggCtX0j84d5I=";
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

    # The runtime jar set: every module jar plus every module's runtime
    # classpath (which holds the dep jars, not the roots themselves) — the
    # transitive closure of the whole reactor, the "one place" the roadmap
    # asks for. Referencing finalAttrs.passthru.modules here makes this
    # derivation depend on every module — the same dependency edge the
    # future distribution assembly will keep using.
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
      nativeBuildInputs = [ modello maven-pom-hook ];
      mavenGroupId = "org.apache.maven";
      compileDependencies = [ plexus-utils ];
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
      compileDependencies = [ plexus-utils ];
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
      compileDependencies = [ plexus-utils ];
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
      compileDependencies = [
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
      # junit-jupiter-api is test scope in this module's pom
      compileDependencies = [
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
      # from pkgs/by-name/ma/maven-resolver. guice (optional, classifier "classes"),
      # guava and failureaccess are runtime-graph declarations — provider's
      # sources import none of them; jcl-over-slf4j is runtime too.
      # slf4j-api comes transitively via maven-resolver-spi, maven-artifact
      # via maven-model-builder, maven-builder-support via model-builder's
      # ModelSource signatures, resolver-named-locks via resolver-impl — in
      # maven's graph those are transitive; here they're explicit.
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
      # resolver modules, built sisu/plexus jars, built asm — plus guice
      # (with "classes" classifier) and plexus-component-annotations, all
      # fetched. guava and failureaccess are compile scope in the pom too,
      # but the sources import neither — they are the runtime-graph
      # companions of guice, so runtimeDependencies. commons-jxpath and
      # commons-io are test scope in the pom. The real jar also carries
      # META-INF/sisu/javax.inject.Named (sisu-maven-plugin), which we skip.
      # toolchains.mdo generates the toolchain model classes (model version
      # 1.1.0, default goals); extension.mdo is pre-site xdoc docs only.
      nativeBuildInputs = [
        modello
        annotation-processor-hook
        maven-pom-hook
        filter-resources-hook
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
      # Compile scope in the pom: built maven siblings, three resolver
      # modules, plexus-utils/interpolation, sisu-plexus (whose jar also
      # ships the org.codehaus.plexus container classes the sources import:
      # PlexusContainer, Context, plexus.logging.*) and the fetched
      # plexus-component-annotations; wagon-provider-api is the one dep
      # that had to be built first (pkgs/by-name/wa/wagon-provider-api).
      compileDependencies = [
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
      compileDependencies = [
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
      # slf4j-simple jar must be on the compile classpath — compile-only,
      # though: the classes are merged into this jar below, and the dist
      # ships no separate slf4j-simple (a standalone jar would even register
      # a second ServiceLogger provider). maven-core is transitive via
      # maven-jline (MessageUtils.builder() returns maven-core's
      # MessageBuilder); here it's explicit.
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

    maven-embedder = buildJavaPackage {
      pname = "maven-embedder";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "maven-embedder";
      # Compile scope in the pom: maven siblings, resolver api/util, the guice
      # family, javax.inject, the plexus jars, sisu-plexus and slf4j-api —
      # plus two pom-transitives made explicit: maven-artifact
      # (InvalidRepositoryException import) and sisu-inject
      # (org.eclipse.sisu.Nullable import, transitive via sisu-plexus).
      # commons-cli is the CLI parsing (CLIManager, MavenCli). The real jar
      # also carries META-INF/sisu/javax.inject.Named (sisu-maven-plugin; the
      # module has two @Named components: SettingsXmlConfigurationProcessor,
      # BootstrapCoreExtensionManager). No resource filtering here.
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
      # Optional compile scope in the pom (slf4j-simple, logback-classic, and
      # logback-core as its compile transitive): still on the module's own
      # compile classpath, and the sources do reference them —
      # MavenSlf4jSimpleFriend pokes slf4j-simple's package-private
      # SimpleLogger/SimpleLoggerFactory (the source-built jar, like
      # maven-slf4j-provider), LogbackConfiguration casts to
      # ch.qos.logback.classic classes. Optional means non-propagating, and
      # the dist ships none of the three: compileOnlyDependencies.
      compileOnlyDependencies = [
        slf4j-simple
        logback-classic
        logback-core
      ];
      # jakarta.annotation-api is compile scope in the pom (upstream comment:
      # "This is required for classpath scanning of annotated components"),
      # but embedder's sources import nothing from it — the annotation
      # classes are needed at runtime, for sisu's component scanning.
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
      # Model + version from maven-embedder/pom.xml's modello-maven-plugin
      # configuration (goals inherited from the root pom = the hook default);
      # MavenCli reads the generated CoreExtensionsXpp3Reader.
      modelloModels = [ "maven-embedder/src/main/mdo/core-extensions.mdo" ];
      modelloVersion = "1.1.0";
    };
  };

  meta = {
    description = "Apache Maven project; module jars under passthru.modules";
  };
})
