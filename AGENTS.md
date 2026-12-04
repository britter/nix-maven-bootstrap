# AGENTS.md

## What this is

Nix flake that builds Apache Maven from source without Maven: the dependency
graph of apache/maven is rebuilt bottom-up as Nix derivations, each compiled
by the generic `buildJavaPackage` builder (`pkgs/build-java-package`). All
code is Nix plus bash setup hooks — there is no Java build tool in this repo.

## Verify changes

No tests, no CI. Verification is building:

```console
nix build .#plexus-utils                       # a single package
nix build .#maven.passthru.modules.maven-core  # one reactor module
nix build .#maven                              # full graph; output is the runnable distribution
```

`nix flake show` / `nix eval .#<pkg>.name` check evaluation without building.
Formatting is treefmt (`treefmt.nix`: nixfmt, deadnix, statix): `nix fmt`
formats the tree, `nix build .#checks.<system>.treefmt` fails on unformatted
or dead code, and the devShell (entered via `.envrc`) installs the same
wrapper as a pre-commit hook (`pre-commit.nix`).

## Package conventions

- One directory per upstream project under `pkgs/by-name/`; multi-module reactors
  (`maven`, `maven-resolver`, `sisu`) are one project derivation with module
  jars under `passthru.modules.<artifactId>`. Modules cross-reference
  siblings via `finalAttrs.passthru.modules.<name>`.
- New package: create `pkgs/by-name/<first two letters>/<name>/package.nix`,
  done — no wiring edit. `callPackage` fills nixpkgs helpers like
  `fetchMavenArtifact` (defined in nixpkgs, not here) and resolves repo-local
  siblings by name; `pkgs/default.nix` is the only wiring left (the builders
  and the slf4j module-jar aliases, see the `compileDependencies` bullet
  below).
- Jars install to `$out/share/java`, never `lib/`. The compile classpath is
  built from each `compileDependencies` entry's `share/java/*`.
- `compileDependencies` mirrors the module pom's compile scope exactly:
  Maven transitivity is flattened by hand (transitives become explicit;
  test-scope deps are omitted). Jars needed only at runtime go in
  `runtimeDependencies` instead — off javac's classpath, still in the
  runtime closure. Two slf4j versions exist — `slf4j_1` for sisu (arg
  `slf4j-api_1`), `slf4j_2` for maven/maven-resolver (args `slf4j-api`,
  `slf4j-simple`).
- Every Java package needs `maven-pom-hook` in `nativeBuildInputs` and a
  `mavenGroupId`; the hook fails the build without it.
- Hook configuration is derivation attributes forwarded to the environment
  (Nix lists arrive space-separated). Unknown attributes are forwarded
  silently: a typo like `modelloModel` produces no error, the hook just
  never sees it.
- `manifest."Automatic-Module-Name"` values come from the upstream
  distribution jars' manifests and are not derivable from the artifactId
  (e.g. maven-builder-support is `org.apache.maven.v3.builder`). Modello model
  paths and versions come from each module's own `pom.xml`.
- `module-info.java` is never compiled; multi-release sources
  `src/main/java<N>` compile per release into `META-INF/versions/<N>`.
- Binary-jar stopgaps (e.g. `logback-classic`, `jsr305`) use `fetchMavenArtifact`
  pinned by SRI hash. A stopgap is a leaf in the runtime classpath: its
  transitives must be hand-resolved from the artifact's pom into the
  consuming dependency lists, including runtime-only ones javac will not
  catch (see the README's Known compromises). The point of the bootstrap is
  to replace them with source builds (the inventory in the README's
  Current status) — don't add new ones casually.

## Pointers

- `pkgs/build-java-package/README.md` is the builder reference: attributes,
  classpath passthru, hook contract; `pkgs/build-java-application` layers a
  `mainClass` bin wrapper on it. The root `README.md` is the project
  doc: design story, reactor pattern, status, roadmap. Read both before
  touching the builders or hooks.
- Comments say only what the code can't: deviations from the pom's scopes,
  non-obvious pins, layout quirks. Don't restate names, repos, versions or
  dependency lists; don't cross-reference the roadmap; a package with
  nothing to explain carries no comment.
- Commits: `<component>: lowercase summary` (e.g. `maven: build maven-core
  module with binary deps`); component is the package name or
  `buildJavaPackage`.
