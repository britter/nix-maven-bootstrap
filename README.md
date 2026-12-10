# nix-maven-bootstrap

Apache Maven built from source, by Nix, without Maven. This flake reconstructs
the dependency graph of [github.com/apache/maven](https://github.com/apache/maven)
as Nix derivations: dependencies are Java packages compiled by a generic Nix
builder, and the graph is reassembled bottom-up into a complete Maven
distribution that can build Maven itself from Maven's own POM build
descriptions.

There is a companion blog post that walks through the design and the
results: [Bootstrapping Apache Maven: Building Maven Without
Maven](https://britter.dev/blog/2026/12/03/nix-maven-bootstrap).

## Why

Bootstrapping Maven with Nix is awkward because the JVM ecosystem assumes
Maven (or Gradle) as the build tool, and both need a dependency repository,
network access, and plugin resolution to do even the smallest build. Nix wants
the opposite: explicit inputs, no network, no implicit state.

This project takes the lowest possible route: forget the POM build machinery
entirely. Compiling Java is just `javac` plus `jar`. Everything Maven does for
you (dependency aggregation, code generation, resource filtering, packaging
metadata) is re-expressed as Nix derivations and setup hooks.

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

Building Maven with the distribution itself requires network access to
Maven Central. The `self-build` passthru packages the build as a script:
clone, full reactor build, freshly built distribution's version
banner:

```bash
nix run .#maven.passthru.self-build
```

## Replacing `pkgs.maven`

The flake exposes an overlay that makes the source-built distribution
nixpkgs' `maven`:

```nix
{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  inputs.nix-maven-bootstrap.url = "github:britter/nix-maven-bootstrap";

  outputs = { self, nixpkgs, nix-maven-bootstrap }:
    let
      pkgs = import nixpkgs {
        system = "x86_64-linux";
        overlays = [ nix-maven-bootstrap.overlays.default ];
      };
    in
    {
      # ... pkgs.maven is now the source-built distribution
    };
}
```

The maven package attaches nixpkgs' Maven build support in its `passthru` —
`mkBuildMavenPackage` (the factory `maven_4` already builds on) and
`buildMavenPackage` bound to the source-built maven — so it survives
`maven.override { jdk_headless = ... }`, which drops attributes merged on
top of a derivation. The overlay adds the factory passthrough that the
attachment resolves through, and rebinds `buildMaven`, whose offline build
derivation does not silently run the binary maven (`buildMaven` itself does
not survive `maven.override`; the deprecated mvn2nix path has no
`.override` consumers). Everything in the nixpkgs manual's
Maven section - `maven.buildMavenPackage`, `mvnHash`, `overrideMavenAttrs`,
`buildOffline`, `manualMvnArtifacts` - works unchanged.

Drop-in contract, and the differences to nixpkgs' binary maven:

- Same install layout: the distribution lives under `$out/maven` (what
  `M2_HOME`-style consumers address), with `$out/bin/mvn` and
  `$out/bin/mvnDebug` wrappers defaulting `JAVA_HOME` to the bundled
  `jdk_headless` — overridable at eval time
  (`maven.override { jdk_headless = ... }`) and at runtime (the env var wins
  over the default).
- `meta.sourceProvenance` is unset: no fetched bytecode ships.
- Known compromises affecting jars-as-libraries (missing
  `module-info.class` in 13 jars, checked-in embedded poms) apply. The one
  that also affected `mvn` runs (old plugins' legacy lookups need
  maven-compat's generated `META-INF/plexus/components.xml`, and without it
  they failed with Guice binding errors) is closed: the descriptor is
  generated in the module's build (see the build hooks below).
- Additive passthrus: `passthru.modules.<artifactId>` (the reactor's module
  jars), `passthru.self-build`, `passthru.tests.distribution-compare`.

### Smoke tests against nixpkgs consumers

The drop-in contract is a claim about code that lives in nixpkgs;
`passthru.tests.smoke-<name>` checks it against real consumers — nixpkgs
packages that call `maven.buildMavenPackage`, built with this distribution:

```console
nix build .#maven.passthru.tests.smoke-<name>
```

`pkgs/maven-smoke.nix` holds the set — small consumers built whole, the
offline `mvn` run included; heavy ones at their `fetchedMavenDeps` fetch, the
maven-sensitive part. A consumer's dependency fetch is a fixed-output
derivation whose hash is nixpkgs' pinned `mvnHash`: passing means the
source-built maven resolved the exact artifact graph nixpkgs pinned; failing
names the artifacts that resolved differently.

Two mechanics, both inherited from how nixpkgs builds these:

- The fetch derivations are content-addressed by `mvnHash`, and nixpkgs CI
  builds them with the binary maven: once substituted, the copy sits in the
  local store and `nix build` skips it. The fetch entries carry
  `allowSubstitutes = false`; on a machine that already substituted them,
  a scratch store forces the local run:

  ```console
  nix build -L --store "$(mktemp -d)" \
    --option substituters '' .#maven.passthru.tests.smoke-checkstyle
  ```

- `overrideMavenAttrs` is broken in nixpkgs for consumers written in the
  `finalAttrs:` form (the wrapper merges the original lambda into the
  override arguments), so the smoke file routes its overrides through the
  derivation attributes instead.

## How it works

### `buildJavaPackage`

The core primitive is `pkgs/build-java-package`, a generic builder that
compiles Java sources and packs them into a jar. It works on
`stdenvNoCC.mkDerivation` and needs only a JDK; there is no Maven or Gradle in
the build. Its [README](pkgs/build-java-package/README.md) is the reference
for the builder's attributes, its classpath passthru, and the hook contract.

Two conventions carry the whole design:

1. Jars go to `$out/share/java`. Every Java package installs its jar(s) there,
   like a library header in a C package.
2. Dependencies build the classpaths. The `compileDependencies` attribute
   lists the packages javac compiles against, and the builder constructs the
   compile-time classpath from each dependency's `$out/share/java/*`;
   `runtimeDependencies` lists packages only the runtime graph needs, and
   `compileOnlyDependencies` packages javac compiles against that the runtime
   graph supplies some other way (or does without). This replaces Maven's
   transitive dependency resolution with the Nix dependency graph: a package
   sees exactly what it declares, and the resolution of what that implies
   happens in Nix. Annotation processors follow the same shape:
   `annotationProcessorDependencies` lists the packages whose jars javac puts
   on `-processorpath` (never the compile classpath), and `annotationProcessors`
   names the processor entrypoint classes.

Applications — the build-time tools the setup hooks drive — are declared
with `pkgs/build-java-application`: a `buildJavaPackage` plus a `mainClass`,
wrapped into a `bin/` entrypoint that runs the built jar against the
package's runtime closure. Reactor projects that assemble a CLI from their
module jars (`modello`) declare the modules as runtime dependencies and
exclude the version conflicts their closures carry.

### Build hooks

The builder knows nothing about Modello, Sisu, or Maven metadata; that is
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
| [`pkgs/by-name/ma/maven-pom-hook`](pkgs/by-name/ma/maven-pom-hook) | `postBuild` | Writes `META-INF/maven/<groupId>/<artifactId>/pom.properties` and copies the module's `pom.xml` into the jar, exactly as `maven-jar-plugin` does for upstream jars. This is what Maven's runtime reads for its own version. |
| [`pkgs/by-name/fi/filter-resources-hook`](pkgs/by-name/fi/filter-resources-hook) | `postBuild` | Substitutes `${placeholder}` tokens in text resources (Maven's process-resources filtering), e.g. `maven-core`'s `build.properties` for the `mvn -version` banner. Configured via `resourceFilterVars`. |
| [`pkgs/by-name/pl/plexus-metadata-generator`](pkgs/by-name/pl/plexus-metadata-generator) | `postBuild` | Generates a module's `META-INF/plexus/components.xml` from the Plexus `@Component` annotations on its compiled classes — the descriptor that `plexus-component-metadata:generate-metadata` produces for upstream's jars (e.g. maven-compat's). Configured via `plexusMetadataClasspath`. |

### Multi-module projects

Maven and Maven Resolver are multi-module reactors: one repository produces
many jars. These are modeled as one project derivation per repository, with
the module jars under `passthru.modules`. Because the project derivation is
built with `finalAttrs`, modules cross-reference jars of the same project:

```nix
passthru.modules = {
  maven-model = buildJavaPackage { ... };
  maven-plugin-api = buildJavaPackage {
    # ...
    compileDependencies = [
      plexus-utils
      finalAttrs.passthru.modules.maven-model
      finalAttrs.passthru.modules.maven-artifact
    ];
  };
};
```

The monorepo source is shared by all modules, and since `fetchFromGitHub` is
content-addressed, every module unpacks the same store path.

## Current status

This flake produces a working Maven distribution without requiring Maven.
Every one of the 51 jars the distribution ships (50 in `lib/`, plus `boot/`'s
plexus-classworlds) is built from source.

The distribution builds Maven from Maven's own POM build descriptions:
running `mvn -DskipTests package` on Apache Maven's source tree (tag
`maven-3.10.3`) with the distribution's `mvn` compiles the full reactor and
assembles a Maven distribution from it; plugins and dependencies are fetched
from Maven Central (see [Usage](#usage) for the exact steps). The result
matches the upstream binary release where compared: the launcher banner
reports the same version and commit, and the per-jar differences are
build-tooling artifacts only, listed under
[Known compromises](#known-compromises).

Packages live in `pkgs/by-name/<first two letters>/<name>/package.nix`, one
directory per upstream project, and are discovered automatically: every such
directory becomes a flake package, and each package's `callPackage` arguments
resolve from nixpkgs plus the repo's own scope. `pkgs/default.nix` holds the
only manual wiring (the builder and the slf4j module-jar aliases).

Built from source:

- `plexus-utils` (two versions: 3.7.0, and 4.1.0 as `plexus-utils_4`
  compiling Modello's source build),
  `plexus-classworlds`, `plexus-interpolation`,
  `plexus-cipher`, `plexus-sec-dispatcher`
- `javax-inject`, `asm`, `slf4j` (two versions: 1.7.36 and 2.0.20; the 2.0.20
  build also produces slf4j-simple, merged into maven-slf4j-provider's jar,
  and jcl-over-slf4j, which wagon-http's pom pins at runtime scope while the
  distribution excludes it from lib/ in favor of commons-logging; the
  1.7.36 build also produces slf4j-nop, the Modello CLI's runtime binding)
- the API-only tier: `servlet-api`, `osgi-core`,
  `javax-annotation-api`, `jakarta-annotation-api`, `javax-el-api`,
  `javax-interceptor-api`, `cdi-api`, `failureaccess`,
  `error-prone-annotations`, `jspecify`, `aopalliance`
- the plain single-module tier: `commons-cli`,
  `commons-codec`, `commons-logging`, `gson`, `guava`, `guice`, `httpclient`, `httpcore`,
  `plexus-component-annotations`
  (2.2.0, the pin of the source-built sisu whose runtime carries it into the
  Modello CLI's classpath),
  `plexus-xml`, `logback` (`logback-core`; `logback-classic` is fetched as a
  binary jar, see below)
- `modello` (source-built: core plus the java/xml/xpp3 plugins under
  `passthru.modules`, used as a build-time tool by the hook), and
  `plexus-metadata-generator` (the descriptor generator from the
  plexus-containers sources, used as a build-time tool by its hook)
- `sisu` (`sisu-inject`, `sisu-plexus`)
- `wagon` (provider-api, file, http-shared, http)
- `maven-resolver` (api, spi, util, named-locks, impl, connector-basic,
  transport-file, transport-apache, transport-wagon)
- `maven`, all fourteen reactor modules: maven-model, maven-settings,
  maven-repository-metadata, maven-plugin-api, maven-artifact,
  maven-builder-support, maven-settings-builder, maven-model-builder,
  maven-resolver-provider, maven-core, maven-compat, maven-jline,
  maven-slf4j-provider, maven-embedder

The project derivation assembles the distribution (upstream's apache-maven
module): `bin/mvn` and `bin/mvnDebug` launchers plus the classworlds config
taken verbatim from the source tree, `boot/`'s plexus-classworlds jar, `conf/`
defaults, and a 50-jar `lib/` holding the reactor modules' runtime closure
minus classworlds plus the wagon wiring (`wagon-file`, `wagon-http`,
`maven-resolver-transport-wagon`) that the distribution pom adds for
maven-compat's wagon lookup. `bin/mvn` falls back to the JDK in the
distribution's closure when neither `JAVA_HOME` nor `java` on PATH exists; the
distribution ships no binary jars.

A handful of jars are still fetched as binary artifacts via
`fetchMavenArtifact`: pins that never ship in the distribution, namely
sisu's test dependencies, logback-classic and
logback's optional compile pins, the annotation-only compile pins (guava's
j2objc-annotations, guice's jsr305), the metadata generator's build
pins (jdom2, qdox), and commons-logging's adapter compile pins
(log4j-1.2-api, log4j-api, jakarta.servlet-api, avalon-framework, logkit).

## Repository layout

```
pkgs/
├── by-name/                 auto-discovered packages (by-name-overlay.nix)
│   ├── ma/maven/            one directory per upstream project; the two-letter
│   ├── ma/maven-pom-hook/   shard is the name's first two letters
│   ├── mo/modello/
│   ├── pl/plexus-utils/
│   └── ...
├── build-java-package/      the generic builder (README.md: builder reference)
├── build-java-application/  application layer on it: mainClass + bin wrapper
└── default.nix              scope wiring: builders + slf4j module-jar aliases
```

## Known compromises

Deviations from the ideal of building everything from upstream git sources,
accepted to keep the bootstrap moving:

- servlet-api is built from a source archive. No git source for 2.5 exists
  (java.net SVN is gone, and `jakartaee/servlet` and Tomcat's git mirror both
  start later), so the package compiles the JSR-154 expert group's own sources
  jar fetched from Maven Central. The bytecode is still compiled here, never
  trusted, but the origin is a Central artifact rather than a project
  repository.
- osgi-core has its source aggregated during fetch. The OSGi Alliance's
  repository is one bnd project per spec package; the eight projects whose
  sources make up the org.osgi.core jar are merged into the Maven standard
  layout in the fetcher's `postFetch`, so the store path holds a re-laid-out
  tree instead of the upstream checkout shape.
- Only jars that end up in Maven's distribution, plus the build-time tooling
  that generates their sources (Modello, plexus-metadata-generator), are built
  from source. The tooling's own classpath is not binary-free: the metadata
  generator runs against fetched jdom2 and qdox jars. The distribution's
  inventory is exactly the 51 jars of archive.apache.org's
  apache-maven-3.10.3 tarball. Binary pins that never ship there stay fetched
  (the list is under [Current status](#current-status)); the goal is a
  distribution with no binary jars, not a flake with none.
- Upstream build-tooling resources are absent. The distribution's jars carry
  files their build tooling generates that this flake's builder has no
  equivalent for: a JPMS `module-info.class` in 13 jars (plexus-utils ships
  its descriptors in-source and matches), the Apache remote-resources bundle
  (`META-INF/DEPENDENCIES`, `LICENSE`, `NOTICE`) plus scattered packaging
  files (guava's proguard configs, sisu's `overview.html`, guice's `BUILD`).
  maven-compat's generated `META-INF/plexus/components.xml` used to be on
  this list and moved off it: the plexus-metadata-generator hook produces
  it in the module's build.
  The distribution assembly is the natural place to add them; its license
  slice is covered already, with every third-party jar shipping its license
  text next to it as `<artifactId>.license` (`boot/` for classworlds), taken
  from the canonical texts in the source tree. Embedded `pom.xml`s are the
  checked-in module poms rather than
  upstream's release-installed ones; only failureaccess differs in content,
  seven more only in line endings.
- Compiler artifacts differ. Upstream's javac 8-era builds carry empty
  synthetic classes (guava 55, httpclient 3, guice 1) that modern javac
  doesn't emit; in exchange this flake's jars carry inert
  annotation-free `package-info.class` files (53 across 6 jars).
- The bytecode floor sits at or above upstream's everywhere: asm and guava
  build at `--release 11` (documented in their packages), the rest at 8. That
  only matters on a Java-8 runtime (open question 2).

## Open Questions

Not yet decided whether these will be included:

1. testClasspath aggregation and running package tests. This could be
   implemented by building the JUnit framework from source and then using
   JUnit's command line runner to run tests.
2. Make the JDK configurable? `buildJavaPackage` could be written to attach
   to a JDK: callers would invoke `jdk.buildJavaPackage`, thereby selecting
   the build JDK. That would require JDKs < 17 to either fail immediately
   (reproducible packing needs the sorted, `--date`-capable jar tool) or the
   builder to ensure reproducible jars by other means (e.g. post-processing
   the archive).
3. Should additional build phases be added, such as processResources instead
   of attaching this work to pre/postBuild?
4. Should the GAV (groupId/artifactId/version) concept be modelled more
   explicitly, e.g. by having `buildMavenPackage` expose `artifactId` and
   `groupId` options and creating `pname` from these components instead of
   using pname for `artifactId`?
5. For `maven-slf4j-provider`'s merged slf4j-simple classes: upstream
   recompiles the slf4j-simple sources into the jar (sources-jar unpack +
   build-helper add-source); this flake builds slf4j-simple once, then
   unpacks the compiled classes jar in an inline `postBuild` and copies the
   classes over. Is it more correct to recompile the sources into the module
   (worth a first-class "extra source set" builder attribute), or is
   compile, unpack, merge fine as-is?
6. Should the bnd tool be built from source, so osgi can be built more
   accurately? The current osgi-core build compiles the API sources with
   plain `javac` (see Known compromises): the jar carries no OSGi bundle
   manifest headers (Bundle-SymbolicName, versioned Export-Package,
   Import-Package), which is what bnd, the OSGi Alliance's actual build tool,
   would generate. bnd is itself a Maven-built multi-module project: the same
   binary-tool-builds-source-tool sequencing question as Modello.
7. Should the custom dependency attributes be replaced with stdenv's input
   attributes? The classpath is aggregated from `compileDependencies`,
   `runtimeDependencies` and `compileOnlyDependencies`; stdenv has
   `nativeBuildInputs` for build-time and `buildInputs` for runtime
   dependencies, and a setup hook could collect the inputs' `$out/share/java`
   jars into the classpath, the way other language builders collect theirs.
   The mapping is not one-to-one: a package that is both compiled against and
   needed at runtime would be declared in two attributes, while
   `compileOnlyDependencies` is build-time-only and would map cleanly onto
   `nativeBuildInputs`.

## AI Disclosure

Most of the code in this repository was written with the assistance of
[OpenCode](https://opencode.ai), an AI coding agent, running
[GLM-5.3-Flash](https://z.ai) as the model. Design decisions, review, and
direction were provided by a human; the bulk of the Nix code, builder
plumbing, and this documentation were drafted by the agent and then curated
by hand.

## License

This project is licensed under the [MIT License](LICENSE).
