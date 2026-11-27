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
the build.

Two conventions carry the whole design:

1. **Jars go to `$out/share/java`.** Every Java package installs its jar(s)
   there, like a library header in a C package.
2. **`deps` builds the classpath.** The `deps` attribute lists dependency
   packages. They are funneled into the build inputs, and the builder
   constructs the compile-time classpath from each dependency's
   `$out/share/java/*`:

   ```nix
   # pkgs/plexus-utils/default.nix
   buildJavaPackage {
     pname = "plexus-utils";
     version = "3.6.4";
     src = fetchFromGitHub { ... };

     nativeBuildInputs = [ maven-pom-hook ];
     mavenGroupId = "org.codehaus.plexus";
     manifest."Automatic-Module-Name" = "org.codehaus.plexus.util";
   }
   ```

   and, for a package with dependencies:

   ```nix
   buildJavaPackage {
     pname = "maven-artifact";
     # ...
     deps = [ plexus-utils ];
   }
   ```

   This replaces Maven's transitive dependency resolution with the Nix
   dependency graph: a package sees exactly what it declares, and the
   resolution of what that implies happens in Nix.

The builder behaves like `mkDerivation`: it takes an attribute set or a
`finalAttrs: ...` function (the fixpoint runs through `lib.makeExtensible`,
so arguments can reference each other). Attributes consumed by the builder:

| Attribute | Meaning | Default |
|---|---|---|
| `src`, `pname`, `version` | as in `mkDerivation` | |
| `subdir` | subdirectory of the checkout to build | `""` |
| `mainSourcesDir` | Java source root, relative to `subdir` | `src/main/java` |
| `deps` | classpath dependencies | `[]` |
| `javaRelease` | `javac --release` for the main sources | `8` |
| `manifest` | extra jar manifest attributes (`name` → `value`), appended to the builder's prefill (`Manifest-Version: 1.0`, `Build-By: Nix`, `Multi-Release: true`) | `{}` |
| `jarName` | installed jar name | `${pname}-${version}.jar` |
| `resourceFilterVars` | `${placeholder}` substitutions for the process-resources hook | none |

Everything else is forwarded to the derivation untouched. That forwarding is
the extension point for build hooks (below): hook-specific attributes become
environment variables the hook reads.

What the builder handles for you:

- Maven standard layout (`src/main/java`), plus multi-release sources under
  `src/main/java<N>`, compiled per release into `META-INF/versions/<N>`
- `module-info.java` is never compiled (consumers here run on the classpath;
  a JPMS descriptor only compiles as a whole module)
- Generated sources in `build/generated-sources` are picked up automatically,
  so hooks can generate Java before the build phase
- `src/main/resources` is copied into the jar
- A prefilled jar manifest (`Manifest-Version: 1.0`, `Build-By: Nix`,
  `Multi-Release: true`), extended through `manifest`

## Build hooks

Hooks are ordinary Nix packages containing a `setup-hook.sh` that registers
itself in a stdenv phase hook. Adding the hook package to
`nativeBuildInputs` activates it; its configuration is passed as derivation
attributes, which arrive in the hook as environment variables (Nix list
attributes arrive space-separated).

This keeps `buildJavaPackage` generic: the builder does not know about
Modello, Sisu, or Maven metadata. It only guarantees a contract —
`runHook preBuild`/`postBuild` around compilation, sources read from
`build/generated-sources`, jar packed from `build/classes` — and hooks plug
into that contract.

| Hook | Runs | Purpose |
|---|---|---|
| [`pkgs/modello`](pkgs/modello) | `preBuild` | Generates Java sources from `.mdo` models with the [Modello](https://codehaus-plexus.github.io/modello/) CLI, e.g. the `maven-model` / `maven-settings` classes. Configured via `modelloModels`, `modelloVersion`, `modelloTypes`, `modelloPluralExceptions`. |
| [`pkgs/annotation-processor-hook`](pkgs/annotation-processor-hook) | sets javac flags | Runs explicit annotation processors during the main compilation (replacing the builder's default `-proc:none`), e.g. the Sisu `SisuIndexAPT6` component indexer. Processor jars go on `-processorpath` only, not on the compile classpath. |
| [`pkgs/maven-pom-hook`](pkgs/maven-pom-hook) | `postBuild` | Writes `META-INF/maven/<groupId>/<artifactId>/pom.properties` and copies the module's `pom.xml` into the jar, exactly as `maven-jar-plugin` does for upstream jars. This is what Maven's runtime reads for its own version. |
| [`pkgs/process-resources-hook`](pkgs/process-resources-hook) | `postBuild` | Substitutes `${placeholder}` tokens in text resources (Maven's process-resources filtering), e.g. `maven-core`'s `build.properties` for the `mvn -version` banner. Configured via `resourceFilterVars`. |

For example, `maven-model` uses the Modello hook like this:

```nix
maven-model = buildJavaPackage (moduleFinalAttrs: {
  pname = "maven-model";
  version = finalAttrs.version;
  src = finalAttrs.src;
  subdir = moduleFinalAttrs.pname;
  nativeBuildInputs = [ modello maven-pom-hook ];
  mavenGroupId = "org.apache.maven";
  deps = [ plexus-utils ];
  manifest."Automatic-Module-Name" = "org.apache.maven.v3.model";
  modelloModels = [ "${moduleFinalAttrs.pname}/src/main/mdo/maven.mdo" ];
  modelloVersion = "4.0.0";
});
```

`modelloModels` and `modelloVersion` mean nothing to `buildJavaPackage`;
they are forwarded to the derivation and picked up by the Modello hook's
environment. A new hook needs no changes to the builder.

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
    deps = [ plexus-utils finalAttrs.passthru.modules.maven-model ];
  };
};
```

The monorepo source is shared by all modules, and since `fetchFromGitHub` is
content-addressed, every module unpacks the same store path.

## Current status

All packages live under `pkgs/`, one directory each, wired together in
`pkgs/default.nix`.

Built from source:

- `plexus-utils`, `plexus-classworlds`, `plexus-interpolation`,
  `plexus-cipher`, `plexus-sec-dispatcher`
- `javax-inject`, `asm`, `slf4j` (two versions: 1.7.36 and 2.0.20)
- `modello` (used as a build-time tool by the hook)
- `sisu` (`sisu-inject`, `sisu-plexus`)
- `wagon-provider-api`
- `maven-resolver` (api, spi, util, named-locks, impl, connector-basic,
  transport-file, transport-apache)
- `maven` — eleven core modules so far: maven-model, maven-settings,
  maven-repository-metadata, maven-plugin-api, maven-artifact,
  maven-builder-support, maven-settings-builder, maven-model-builder,
  maven-resolver-provider, maven-core, maven-compat

Still fetched as binary jars via `fetchMavenArtifact` (pinned by hash from
Maven's own root POM pins): the Guice family (`guice`, `guava`,
`failureaccess`), `plexus-component-annotations`, and a few resolver
dependencies (`gson`, `httpclient`, `httpcore`, `commons-codec`). Each of
these is a candidate for building from source later; the point of the
bootstrap is to shrink that set until Maven no longer needs itself.

## Usage

```console
# everything the flake exposes
nix flake show

# a single jar
nix build .#plexus-utils

# a module of the maven reactor
nix build .#maven.passthru.modules.maven-core

# the maven project derivation (currently a placeholder collecting the
# module jars under $out/lib, until the distribution assembly exists)
nix build .#maven
```

Jars land in `share/java/<name>-<version>.jar`; `passthru.modules.<artifactId>`
gives you the individual module jars of a reactor project.

## Repository layout

```
pkgs/
├── build-java-package/      the generic builder
├── modello/                 hooks: setup-hook.sh + tool/package
├── annotation-processor-hook/
├── maven-pom-hook/
├── process-resources-hook/
├── plexus-utils/            one directory per upstream project
├── plexus-classworlds/
├── ...
├── maven-resolver/
├── maven/
└── default.nix              wires the graph together
```

## Roadmap

1. Build the remaining Maven reactor modules (`maven-embedder`,
   `maven-jline`, `maven-slf4j-provider`)
2. Build the remaining binary-copied dependencies from source
3. Build a way to assemble a runtime classpath by aggregating all
   transitive dependency jars into one place.
4. Assemble the distribution (`bin/mvn`, boot prefix, classworlds
   configuration) so Nix produces a working `mvn`
5. Feed that `mvn` Maven's own POMs and verify it can build itself
