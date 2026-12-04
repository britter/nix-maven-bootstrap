# Upstream's Gradle build cross-compiles the core module to Java-5 bytecode;
# modern javac's floor is --release 9, and upstream's own build config says 11.
{
  lib,
  fetchFromGitLab,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage (finalAttrs: {
  pname = "asm";
  version = "9.11.1";

  src = fetchFromGitLab {
    domain = "gitlab.ow2.org";
    owner = "asm";
    repo = "asm";
    rev = "ASM_${lib.replaceStrings [ "." ] [ "_" ] finalAttrs.version}";
    hash = "sha256-e+NupQ0caya+FJlrYWLSWvMHNOoZP7CsGuZGv6G7Mac=";
  };

  sourceRoot = "${finalAttrs.src.name}/asm";
  javaRelease = 11;

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "org.ow2.asm";

  # asm's own license text is BSD-3-Clause — upstream's rendered distribution
  # ships the BSD-3-Clause text for it
  meta.license = lib.licenses.bsd3;
})
