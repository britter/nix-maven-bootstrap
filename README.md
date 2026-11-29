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
   runtime graph needs. This replaces Maven's transitive dependency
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
  also builds slf4j-simple for the maven provider's class merge)
- `modello` (used as a build-time tool by the hook)
- `sisu` (`sisu-inject`, `sisu-plexus`)
- `wagon-provider-api`
- `maven-resolver` (api, spi, util, named-locks, impl, connector-basic,
  transport-file, transport-apache)
- `maven` — all fourteen reactor modules: maven-model, maven-settings,
  maven-repository-metadata, maven-plugin-api, maven-artifact,
  maven-builder-support, maven-settings-builder, maven-model-builder,
  maven-resolver-provider, maven-core, maven-compat, maven-jline,
  maven-slf4j-provider, maven-embedder

Still fetched as binary jars via `fetchMavenArtifact` (pinned by hash from
Maven's own root POM pins) — the full inventory, with per-package
breakdown, is under Roadmap item 4 below. The point of the bootstrap is
to shrink that set until Maven no longer needs itself.

## Usage

```console
# everything the flake exposes
nix flake show

# a single jar
nix build .#plexus-utils

# a module of the maven reactor
nix build .#maven.passthru.modules.maven-core

# the maven project derivation: collects every module jar plus every
# dependency jar (the runtime classpath closure) under $out/lib — the raw
# material for the distribution assembly
nix build .#maven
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

1. A compile-only dependency scope in `buildJavaPackage`: dependencies
   javac compiles against that do not propagate into
   `passthru.runtimeClasspath` — Maven's provided scope, non-transitive
   at runtime; the mirror of `runtimeDependencies`. Mechanically: extend
   javac's classpath, keep the deps (and their transitive closures) out
   of the `runtimeClasspath` fold. The distribution assembly (item 2) is
   the first real consumer of `runtimeClasspath`, and today's closure is
   wrong without this: sisu's provided-scope guice 4.2.3 propagates next
   to maven's own guice 5.1.0, slf4j-api 1.7.36 next to maven's 2.0.20,
   junit/testng/servlet-api ride along as sisu build-time baggage, and
   `maven-slf4j-provider` merges the slf4j-simple classes into its own
   jar, yet the standalone slf4j-simple jar still rides the runtime
   classpath
2. Assemble the distribution (`bin/mvn`, boot prefix, classworlds
   configuration) so Nix produces a working `mvn`. This requires solving
   item 6 first.
3. Feed that `mvn` Maven's own POMs and verify it can build itself
4. Build the remaining binary-copied dependencies from source — all
   ordinary library builds without circularity. Inventory, pinned by SRI
   hash from the versions in the respective root poms:
   - `maven` — guice (classifier "classes"), guava, failureaccess,
     plexus-component-annotations, jakarta.annotation-api, commons-cli,
     logback-classic, logback-core
   - `maven-resolver` — gson, httpclient, httpcore, commons-codec
   - `sisu` — provided/compile scope of its own build: guice 4.2.3,
     guice-servlet, servlet-api 2.5, osgi-core, javax-annotation-api,
     cdi-api, junit, junit-jupiter-api, testng, plexus-component-annotations
5. Build Modello from source (or replace the generated-classes need some
   other way): `pkgs/by-name/mo/modello` wraps jars fetched from Maven
   Central (modello-core/-plugins plus their runtime closure — sisu, guice,
   asm, plexus, slf4j), and every `.mdo`-generating module depends on it.
   Modello's own build expects Maven, which is what this flake is trying to
   produce — but the binary tool can build the source tool, so this is a
   sequencing problem, not circularity. Its pinned versions (sisu 1.1.2,
   plexus-utils 4.1.0, slf4j 1.7.36, ...) are independent of the
   source-built graph; a source build collapses that divergence and makes
   the bootstrap self-contained.
6. Handle runtime classpath aggregation for binary dependencies fetched
   with `fetchMavenArtifact`. Either the transitive dependency graph is
   derived somehow and those artifacts are fetched explicitly, or all
   binary dependencies are converted to source dependencies as per item 4.
7. Expose an overlay that sets this maven as `pkgs.maven`. This requires
   re-attaching at least `maven.buildMavenPackage` to this maven, and
   preserving upstream maven's other config options and passthrus, so that
   the Nix-built maven becomes a drop-in replacement.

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

## AI Disclosure

Most of the code in this repository was written with the assistance of
[OpenCode](https://opencode.ai), an AI coding agent, running
[GLM-5.3-Flash](https://z.ai) as the model. Design decisions, review, and
direction were provided by a human; the bulk of the Nix code, builder
plumbing, and this documentation were drafted by the agent and then curated
by hand.

## License

This project is licensed under the [MIT License](LICENSE).
