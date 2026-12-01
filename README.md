# nix-maven-bootstrap

Apache Maven built from source, by Nix, without Maven. This flake reconstructs
the dependency graph of [github.com/apache/maven](https://github.com/apache/maven)
as Nix derivations: every dependency is a Java package compiled by a generic
Nix builder, and the graph is reassembled bottom-up until a full Maven
distribution can be produced.

The end goal is a Nix-built Maven distribution that is able to build Maven
itself from Maven's own POM build descriptions.

## Why

Bootstrapping Maven with Nix is awkward because the JVM ecosystem assumes
Maven (or Gradle) as the build tool, and both need a dependency repository,
network access, and plugin resolution to do even the smallest build. Nix wants
the opposite: explicit inputs, no network, no implicit state.

This project takes the lowest possible route: forget the POM build machinery
entirely. Compiling Java is just `javac` plus `jar`. Everything Maven does for
you — dependency aggregation, code generation, resource filtering, packaging
metadata — is re-expressed as Nix derivations and setup hooks.

## `buildJavaPackage`

The core primitive is `pkgs/build-java-package`, a generic builder that
compiles Java sources and packs them into a jar. It works on
`stdenvNoCC.mkDerivation` and needs only a JDK; there is no Maven or Gradle in
the build. Its [README](pkgs/build-java-package/README.md) is the reference
for the builder's attributes, its classpath passthru, and the hook contract.

Two conventions carry the whole design:

1. **Jars go to `$out/share/java`.** Every Java package installs its jar(s)
   there, like a library header in a C package.
2. **Dependencies build the classpaths.** The `compileDependencies`
   attribute lists the packages javac compiles against, and the builder
   constructs the compile-time classpath from each dependency's
   `$out/share/java/*`; `runtimeDependencies` lists packages only the
   runtime graph needs, and `compileOnlyDependencies` packages javac
   compiles against that the runtime graph supplies some other way (or does
   without). This replaces Maven's transitive dependency
   resolution with the Nix dependency graph: a package sees exactly what it
   declares, and the resolution of what that implies happens in Nix.

## Build hooks

The builder knows nothing about Modello, Sisu, or Maven metadata — that is
expressed as *hooks*: ordinary Nix packages containing a `setup-hook.sh` that
registers in a stdenv phase hook. The activation and configuration mechanics
and the builder-side contract (`preBuild`/`postBuild`, generated sources,
jar packing) are documented in the
[builder README](pkgs/build-java-package/README.md#build-hooks); each hook
documents its own configuration attributes in its file-header comment. The
hooks in this repo:

| Hook | Runs | Purpose |
|---|---|---|
| [`pkgs/by-name/mo/modello`](pkgs/by-name/mo/modello) | `preBuild` | Generates Java sources from `.mdo` models with the [Modello](https://codehaus-plexus.github.io/modello/) CLI, e.g. the `maven-model` / `maven-settings` classes. Configured via `modelloModels`, `modelloVersion`, `modelloTypes`, `modelloPluralExceptions`. |
| [`pkgs/by-name/an/annotation-processor-hook`](pkgs/by-name/an/annotation-processor-hook) | sets javac flags | Runs explicit annotation processors during the main compilation (replacing the builder's default `-proc:none`), e.g. the Sisu `SisuIndexAPT6` component indexer. Processor jars go on `-processorpath` only, not on the compile classpath. |
| [`pkgs/by-name/ma/maven-pom-hook`](pkgs/by-name/ma/maven-pom-hook) | `postBuild` | Writes `META-INF/maven/<groupId>/<artifactId>/pom.properties` and copies the module's `pom.xml` into the jar, exactly as `maven-jar-plugin` does for upstream jars. This is what Maven's runtime reads for its own version. |
| [`pkgs/by-name/fi/filter-resources-hook`](pkgs/by-name/fi/filter-resources-hook) | `postBuild` | Substitutes `${placeholder}` tokens in text resources (Maven's process-resources filtering), e.g. `maven-core`'s `build.properties` for the `mvn -version` banner. Configured via `resourceFilterVars`. |

## Multi-module projects

Maven and Maven Resolver are multi-module reactors: one repository produces
many jars. These are modeled as one project derivation per repository, with
the module jars under `passthru.modules`. Because the project derivation is
built with `finalAttrs`, modules cross-reference jars of the same project:

```nix
passthru.modules = {
  maven-model = buildJavaPackage { ... };
  maven-settings = buildJavaPackage {
    # ...
    compileDependencies = [ plexus-utils finalAttrs.passthru.modules.maven-model ];
  };
};
```

The monorepo source is shared by all modules, and since `fetchFromGitHub` is
content-addressed, every module unpacks the same store path.

## Current status

Packages live in `pkgs/by-name/<first two letters>/<name>/package.nix`, one
directory per upstream project, and are discovered automatically: every such
directory becomes a flake package, and each package's `callPackage` arguments
resolve from nixpkgs plus the repo's own scope. `pkgs/default.nix` holds the
only manual wiring (the builder and the slf4j module-jar aliases).

Built from source:

- `plexus-utils`, `plexus-classworlds`, `plexus-interpolation`,
  `plexus-cipher`, `plexus-sec-dispatcher`
- `javax-inject`, `asm`, `slf4j` (two versions: 1.7.36 and 2.0.20; slf4j_2
  also builds slf4j-simple for the maven provider's class merge and
  jcl-over-slf4j for the resolver's apache transport)
- the API-only tier: `servlet-api`, `osgi-core`,
  `javax-annotation-api`, `jakarta-annotation-api`, `javax-el-api`,
  `javax-interceptor-api`, `cdi-api`, `failureaccess`,
  `error-prone-annotations`, `jspecify`, `aopalliance`
- the plain single-module tier: `commons-cli`,
  `commons-codec`, `gson`, `guava`, `guice`, `httpclient`, `httpcore`,
  `plexus-component-annotations`
  (2.2.0; modello's tool classpath moved off its own 2.1.0 pin),
  `plexus-xml`, `logback` (`logback-core`; `logback-classic` is still
  binary)
- `modello` (used as a build-time tool by the hook)
- `sisu` (`sisu-inject`, `sisu-plexus`)
- `wagon` (provider-api, file, http-shared, http)
- `maven-resolver` (api, spi, util, named-locks, impl, connector-basic,
  transport-file, transport-apache, transport-wagon)
- `maven` — all fourteen reactor modules: maven-model, maven-settings,
  maven-repository-metadata, maven-plugin-api, maven-artifact,
  maven-builder-support, maven-settings-builder, maven-model-builder,
  maven-resolver-provider, maven-core, maven-compat, maven-jline,
  maven-slf4j-provider, maven-embedder

The project derivation itself assembles the distribution (upstream's
apache-maven module): `bin/mvn` and `bin/mvnDebug` launchers plus the
classworlds config, taken verbatim from the source tree (the upstream
assembly ships them unfiltered), `boot/`'s plexus-classworlds jar, `conf/`
defaults, and a 50-jar `lib/` — the reactor runtime closure minus
classworlds, plus the wagon wiring (`wagon-file`, `wagon-http`,
`maven-resolver-transport-wagon`) that the distribution pom adds for
maven-compat's wagon lookup and no reactor module depends on. `bin/mvn`
falls back to the JDK in the distribution's closure when neither
`JAVA_HOME` nor `java` on PATH exists; the distribution ships no binary
jars.

Still fetched as binary jars via `fetchMavenArtifact`: pins that never ship
in the distribution — modello's tool closure, sisu's test deps,
logback-classic and logback's optional compile pins, and the annotation-only
compile pins (guava's j2objc-annotations, guice's jsr305). Every jar in the
distribution itself is built from source. The point of the bootstrap is to
shrink the binary set until Maven no longer needs itself.

A per-entry comparison of all 51 distribution jars (50 in `lib/`, plus
`boot/`'s plexus-classworlds) against these source-built jars found no
functional differences; the standing deltas are build-tooling artifacts,
listed under Known compromises.

The end goal is demonstrated: fed Maven's own POM build descriptions (the
maven-3.10.2 source tree), the distribution's `mvn` compiles the whole
reactor and assembles a Maven distribution from it (`mvn -DskipTests
package`, plugins and dependencies fetched from Maven Central). The result
matches the upstream binary release where compared: the launcher banner
reports the same version and commit, the jar set matches modulo the
deliberate deltas, and the `<artifactId>.license` texts it ships are
byte-identical to ours.

## Usage

```console
# everything the flake exposes
nix flake show

# a single jar
nix build .#plexus-utils

# a module of the maven reactor
nix build .#maven.passthru.modules.maven-core

# the maven distribution: upstream's apache-maven layout assembled from
# the source-built jars — bin/mvn, boot/ classworlds, conf/, and the
# 50-jar lib/; a working mvn
nix build .#maven
./result/bin/mvn --version
```

Jars land in `share/java/<name>-<version>.jar`; `passthru.modules.<artifactId>`
gives you the individual module jars of a reactor project.

## Repository layout

```
pkgs/
├── by-name/                 auto-discovered packages (by-name-overlay.nix)
│   ├── an/annotation-processor-hook/
│   ├── ma/maven/            one directory per upstream project; the two-letter
│   ├── ma/maven-pom-hook/   shard is the name's first two letters
│   ├── mo/modello/
│   ├── pl/plexus-utils/
│   └── ...
├── build-java-package/      the generic builder (README.md: builder reference)
└── default.nix              scope wiring: builder + slf4j module-jar aliases
```

## Roadmap

Ordered by impact toward the end goal:

1. Add distribution verification checks: compare the list of jars in our
   distribution against upstream's, and compare jar contents where that
   makes sense. Known deltas, all deliberate: some libraries build newer
   than upstream's pins (jar filenames carry versions),
   `error_prone_annotations`' artifact naming, and the rendered `LICENSE`'s
   embedded dependency listing. Add a simple Maven project as a test build. If possible,
   add a check that builds the upstream distribution from the upstream
   GitHub sources, using the pom.xml descriptions — essentially automating
   the manual self-build verification. The challenge: that build requires
   network access to talk to Maven Central.
2. Build Modello from source (or replace the generated-classes need some
   other way): `pkgs/by-name/mo/modello` wraps jars fetched from Maven
   Central (modello-core/-plugins plus their runtime closure — sisu, guice,
   asm, plexus, slf4j), and every `.mdo`-generating module depends on it.
   Modello's own build expects Maven, which is what this flake is trying to
   produce — but the binary tool can build the source tool, so this is a
   sequencing problem, not circularity. Its pinned versions (sisu 1.1.2,
   plexus-utils 4.1.0, slf4j 1.7.36, ...) are independent of the
   source-built graph; a source build collapses that divergence and makes
   the bootstrap self-contained.
3. Expose an overlay that sets this maven as `pkgs.maven`. This requires
   re-attaching at least `maven.buildMavenPackage` to this maven, and
   preserving upstream maven's other config options and passthrus, so that
   the Nix-built maven becomes a drop-in replacement.

## Known compromises

Deviations from the ideal of building everything from upstream git
sources, accepted to keep the bootstrap moving:

- **servlet-api is built from a source archive.** No git source for 2.5
  exists — java.net SVN is gone, and `jakartaee/servlet` and Tomcat's git
  mirror both start later — so the package compiles the JSR-154 expert
  group's own sources jar fetched from Maven Central. The bytecode is still
  compiled here, never trusted, but the origin is a Central artifact rather
  than a project repository.
- **osgi-core has its source aggregated during fetch.** The OSGi Alliance's
  repository is one bnd project per spec package; the eight projects whose
  sources make up the org.osgi.core jar are merged into the Maven standard
  layout in the fetcher's `postFetch`, so the store path holds a
  re-laid-out tree, not the upstream checkout shape.
- **Only jars that end up in Maven's distribution are built from source.**
  The inventory is exactly the 51 jars of archive.apache.org's
  apache-maven-3.10.2 tarball — 50 in `lib/` plus `boot/`'s
  plexus-classworlds. Binary pins that never ship there stay fetched
  (modello's tool closure, sisu's test deps, logback-classic, logback's
  optional compile pins, and the annotation-only compile pins guava's
  j2objc-annotations and guice's jsr305); the goal is a distribution with
  no binary jars, not a flake with none.
- **Upstream build-tooling resources are absent.** The distribution's jars
  carry files their build tooling generates that our builder has no
  equivalent for: a JPMS `module-info.class` in 13 jars (plexus-utils ships
  its descriptors in-source and matches ours), the Apache
  remote-resources bundle (`META-INF/DEPENDENCIES`, `LICENSE`, `NOTICE`)
  plus scattered packaging files (guava's proguard configs, sisu's
  `overview.html`, guice's `BUILD`), and maven-compat's generated
  `META-INF/plexus/components.xml` (we fall back to runtime annotation
  scanning, documented in the module). Natural work for the distribution
  assembly — its distribution-level slice now ships: every third-party
  jar carries its license text next to it as `<artifactId>.license`
  (`boot/` for classworlds), taken from the canonical texts the source
  tree ships, byte-identical to upstream's rendered set. Embedded
  `pom.xml`s are the checked-in module poms rather than
  upstream's release-installed ones; only failureaccess differs in
  content, seven more only in line endings.
- **Compiler artifacts.** Upstream's javac-7-era builds carry synthetic
  enum-switch holder classes (guava 55, httpclient 3, guice 1) that javac
  11+ nestmates don't emit; in exchange ours carry inert annotation-free
  `package-info.class` files (53 across 6 jars).
- **Bytecode floor.** Ours is at or above upstream everywhere; asm and
  guava build at `--release 11` (documented in their packages), the rest
  at 8 — only relevant to a Java-8 runtime, i.e. open question 2.

## Open Questions

Not decided whether this things will be included or not:

1. testClasspath aggreagtion and running package tests. This could be
   implemented by building JUnit framework from source and then using
   JUnit's command line runner to run tests.
2. Make the JDK configurable? `buildJavaPackage` could be written to attach
   to a JDK — callers would invoke `jdk.buildJavaPackage`, thereby selecting
   the build JDK. That would require JDKs < 17 to either fail immediately
   (reproducible packing needs the sorted, `--date`-capable jar tool) or the
   builder to ensure reproducible jars by other means (e.g. post-processing
   the archive).
3. Should annotation processing be a hook or should it be built into
   `buildJavaPackage`?
4. Should additional build phases be added, such as processResources instead
   of attaching this work to pre/postBuild?
5. Should the GAV (groupId/artifactId/version) concept be modelled more
   explicitly, e.g. by having `buildMavenPackage` expose `artifactId` and
   `groupId` options and creating `pname` from these components instead of
   using pname for `artifactId`?
6. For `maven-slf4j-provider`'s merged slf4j-simple classes: upstream
   recompiles the slf4j-simple sources into the jar (sources-jar unpack +
   build-helper add-source); we build slf4j-simple once, then unpack the
   binary classes jar in an inline `postBuild` and copy the classes over.
   Are we more correct recompiling the sources into the module (worth a
   first-class "extra source set" builder attribute), or is compile,
   unpack, merge fine as-is?
7. Should we try to build the bnd tool from source, so we can more
   accurately build osgi? The current osgi-core build compiles the API
   sources with plain `javac` (see Known compromises): the jar carries no
   OSGi bundle manifest headers (Bundle-SymbolicName, versioned
   Export-Package, Import-Package) — what bnd, the OSGi Alliance's actual
   build tool, would generate. bnd is itself a Maven-built multi-module
   project: the same binary-tool-builds-source-tool sequencing question as
   Modello (roadmap item 2).

## AI Disclosure

Most of the code in this repository was written with the assistance of
[OpenCode](https://opencode.ai), an AI coding agent, running
[GLM-5.3-Flash](https://z.ai) as the model. Design decisions, review, and
direction were provided by a human; the bulk of the Nix code, builder
plumbing, and this documentation were drafted by the agent and then curated
by hand.

## License

This project is licensed under the [MIT License](LICENSE).
