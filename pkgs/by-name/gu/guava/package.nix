# j2objc-annotations is compile scope in the module pom and imported by the
# sources, but never ships in the distribution — fetched binary and kept off
# the runtime graph, exactly how the dist runs guava without it.
# listenablefuture (the pom's empty marker artifact) is dropped. Upstream
# compiles sun.misc.Unsafe with -source/-target 8; --release 8 does not see
# it, so bytecode is Java 11 — javac 8-era builds also emit 55 empty
# synthetic classes (a type-use annotation artifact) that modern javac
# doesn't, so the -target 8 jar carries them.
{
  lib,
  fetchFromGitHub,
  fetchMavenArtifact,
  buildJavaPackage,
  maven-pom-hook,
  failureaccess,
  error-prone-annotations,
  jspecify,
}:
let
  j2objc-annotations = fetchMavenArtifact {
    groupId = "com.google.j2objc";
    artifactId = "j2objc-annotations";
    version = "3.1";
    hash = "sha256-hNOhUFGEhfgUDqmbiphWVnSWKfZDPJK4DHWzaro7CZs=";
  };
in
buildJavaPackage (finalAttrs: {
  pname = "guava";
  version = "33.8.0-jre";

  src = fetchFromGitHub {
    owner = "google";
    repo = "guava";
    tag = "v33.8.0";
    hash = "sha256-JN/XkNjhMf3MvkSe447BC9957ov47Bp4/ys5c47DMtg=";
  };

  sourceRoot = "${finalAttrs.src.name}/guava";
  mainSourcesDir = "src";

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "com.google.guava";

  meta.license = lib.licenses.asl20;

  compileDependencies = [
    error-prone-annotations
    failureaccess
    jspecify
  ];
  compileOnlyDependencies = [ j2objc-annotations ];

  javaRelease = 11;
})
