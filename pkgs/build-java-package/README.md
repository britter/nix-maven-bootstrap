# buildJavaPackage

Generic builder for Java packages: compiles Java sources with `javac` and
packs them into a jar, on `stdenvNoCC.mkDerivation`, needing only a JDK —
there is no Maven or Gradle in the build. It is the core primitive of this
repository; the [root README](../../README.md) tells the project story (why,
status, roadmap), this file is the builder reference.

The JDK is nixpkgs' default `jdk`, chosen once in the scope wiring
(`pkgs/default.nix`) and not changeable per package: the builder prepends its
own `jdk` to `nativeBuildInputs`, which shadows any JDK a caller adds. It
must be JDK 17 or newer so jars pack reproducibly (sorted entry order, `jar
--date` timestamps); older JDKs fail the build.

## Two conventions

1. **Jars go to `$out/share/java`.** Every Java package installs its jar(s)
   there, like a library header in a C package.
2. **Dependencies build the classpaths.** The `compileDependencies`
   attribute lists the packages javac compiles against, and the builder
   constructs the compile-time classpath from each dependency's
   `$out/share/java/*`; `runtimeDependencies` lists packages only the
   runtime graph needs; `compileOnlyDependencies` lists packages javac
   compiles against that the runtime graph supplies some other way (or does
   without). Together they replace Maven's transitive dependency
   resolution with the Nix dependency graph: a package sees exactly what it
   declares, and the resolution of what that implies happens in Nix.

   ```nix
   # pkgs/by-name/pl/plexus-utils/package.nix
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
     compileDependencies = [ plexus-utils ];
   }
   ```

   This replaces Maven's transitive dependency resolution with the Nix
   dependency graph: a package sees exactly what it declares, and the
   resolution of what that implies happens in Nix.

## Attributes

The builder behaves like `mkDerivation`: it takes an attribute set or a
`finalAttrs: ...` function (the fixpoint runs through `lib.makeExtensible`,
so arguments can reference each other). Attributes consumed by the builder:

| Attribute | Meaning | Default |
|---|---|---|
| `src`, `pname`, `version`, `sourceRoot` | as in `mkDerivation` | |
| `mainSourcesDir` | Java source root, relative to `sourceRoot` | `src/main/java` |
| `compileDependencies` | jars javac compiles against; they propagate at runtime. Maven's transitivity is flattened by hand: transitives become explicit, test-scope deps are omitted | `[]` |
| `runtimeDependencies` | jars only the runtime graph needs — kept off javac's classpath, still in the runtime closure (Maven runtime scope, or pom compile scope the sources never import) | `[]` |
| `compileOnlyDependencies` | jars javac compiles against that do not propagate: Maven's provided scope (the container provides them at runtime), or compile scope the runtime graph satisfies some other way (e.g. classes merged into the module's own jar). They — and their transitive closures — stay out of `passthru.runtimeClasspath` | `[]` |
| `annotationProcessorDependencies` | jars on javac's `-processorpath` only: annotation processors run during the main compilation. They stay off the compile classpath and out of both classpath passthrus | `[]` |
| `annotationProcessors` | processor entrypoint classes (FQCNs), passed as javac `-processor`; processors left unlisted are discovered via `META-INF/services` on the processor path | none |
| `javaRelease` | `javac --release` for the main sources | `8` |
| `javacFlags` | extra flags appended to every `javac` invocation, one flag per list element (e.g. `-parameters`) | none |
| `manifest` | extra jar manifest attributes (`name` → `value`), appended to the builder's prefill (`Manifest-Version: 1.0`, `Build-By: Nix`, `Multi-Release: true`) | `{}` |
| `exclusions` | derivations dropped from the runtime closure wherever the fold finds them (by outPath) — a dependency's transitive graph carries a jar a conflicting version supersedes on this classpath. Must be part of the closure | `[]` |
| `jarName` | installed jar name | `${pname}-${version}.jar` |
| `resourceFilterVars` | `${placeholder}` substitutions for the filter-resources hook | none |

Everything else is forwarded to the derivation untouched. That forwarding is
the extension point for build hooks (below): hook-specific attributes become
environment variables the hook reads.

## Classpath graph

Every built package exposes its classpath graph through `passthru`:

| Passthru attribute | Meaning |
|---|---|
| `passthru.compileClasspath` | the declared `compileDependencies` plus `compileOnlyDependencies` — what javac compiles against |
| `passthru.runtimeClasspath` | the declared compile and runtime dependencies plus every dep's `runtimeClasspath`, applied recursively: the transitive runtime dependency closure, deduplicated and sorted by `pname`-`version`. Compile-only dependencies — and their transitive closures — are excluded, and `exclusions` entries are dropped wherever the fold finds them. Excludes the module's own jar and build-time tools (hook jars, annotation processor jars); deps without the attribute (binary stopgaps from `fetchMavenArtifact`) are leaves and contribute themselves only |

Both classpaths are in a canonical order (`classpathOrder` in
`pkgs/default.nix`): reordering a dependency declaration cannot change the
classpath, and with it the derivation. The order itself carries no meaning —
no single classpath here contains duplicate classes, and the distribution's
`lib/` is globbed at runtime. If two jars on one classpath ever overlap,
that is a graph bug to fix, not an ordering knob.

The jar set needed to run against a package is
`[ pkg ] ++ pkg.passthru.runtimeClasspath`; the distribution's `lib/` is the
union of that over the reactor modules, collected by the maven package
itself. The closure follows the propagating graph (compile + runtime
scopes), so provided-scope and optional jars — sisu's guice 4.2.3 and junit
family, the standalone slf4j-simple whose classes `maven-slf4j-provider`
merges into its own jar, embedder's logback — stay out of it. The maven
package's assembly completes this set to exactly upstream's 50-jar `lib/`:
it drops plexus-classworlds (the launcher keeps it on `-classpath` alone,
in `boot/`) and adds the wagon wiring the upstream distribution pom
declares (`wagon-file`, `wagon-http`, `maven-resolver-transport-wagon`) —
every jar in it built from source.

A dependency's transitive runtime graph can carry a jar that a conflicting
version supersedes on this classpath — plexus-utils 3.x, propagated by
sisu-plexus, against the 4.x the modello modules compile against.
`exclusions` names such derivations: the runtime closure drops them wherever
the fold finds it (compared by outPath), on the passthru with it. An
exclusion that is not part of the closure is an error — a no-op exclusion
means the conflict it resolves did not resolve. The compile classpath is
never affected: it does not fold, it is exactly what is declared. A
derivation that builds no classes (`dontBuild`) packs no jar.

## What the builder handles for you

- Maven standard layout (`src/main/java`), plus multi-release sources under
  `src/main/java<N>`, compiled per release into `META-INF/versions/<N>`
- `module-info.java` is never compiled (consumers here run on the classpath;
  a JPMS descriptor only compiles as a whole module)
- Generated sources in `build/generated-sources` are picked up automatically,
  so hooks can generate Java before the build phase
- `src/main/resources` is copied into the jar
- A prefilled jar manifest (`Manifest-Version: 1.0`, `Build-By: Nix`,
  `Multi-Release: true`), extended through `manifest`
- Reproducible jar packing: every entry is stamped from `SOURCE_DATE_EPOCH`
  (via `jar --date`), not the current time, so a rebuild of the same inputs
  yields a byte-identical jar. `SOURCE_DATE_EPOCH` is stdenv's (fallback:
  1980-01-01); packages can set it through `env` and it is clamped to the
  zip timestamp floor (1980-01-01T00:00:02Z). Entry order is the jar tool's
  own lexicographic sort — not the filesystem's directory order — so it does
  not vary between build machines

## Java applications

`pkgs/build-java-application` layers a runnable application on top of
`buildJavaPackage`: the same attributes, plus `mainClass` — the entrypoint
class — and the build installs a `makeWrapper` script at `$out/bin/<pname>`
that runs the built jar against the package's transitive runtime closure:

```nix
buildJavaApplication {
  pname = "plexus-metadata-generator";
  # ... buildJavaPackage attributes: src, compileDependencies, ...
  mainClass = "org.codehaus.plexus.metadata.cli.Main";
}
```

An application that packs no jar of its own (`dontBuild`, the
reactor-assembly case) wraps `passthru.runtimeClasspath` alone — shape the
closure with `exclusions` (above).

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
into that contract. The hooks in this repository (modello,
maven-pom-hook, filter-resources-hook) are indexed in the
[root README](../../README.md#build-hooks); each hook documents its own
configuration attributes in its file-header comment.

For example, `maven-model` uses the Modello hook like this:

```nix
maven-model = buildJavaPackage (moduleFinalAttrs: {
  pname = "maven-model";
  version = finalAttrs.version;
  src = finalAttrs.src;
  # the checkout unpacks to the fetcher's name (src.name)
  sourceRoot = "${finalAttrs.src.name}/${moduleFinalAttrs.pname}";
  nativeBuildInputs = [ modello maven-pom-hook ];
  mavenGroupId = "org.apache.maven";
  compileDependencies = [ plexus-utils ];
  manifest."Automatic-Module-Name" = "org.apache.maven.v3.model";
  modelloModels = [ "src/main/mdo/maven.mdo" ];
  modelloVersion = "4.0.0";
});
```

`modelloModels` and `modelloVersion` mean nothing to `buildJavaPackage`;
they are forwarded to the derivation and picked up by the Modello hook's
environment. A new hook needs no changes to the builder.
