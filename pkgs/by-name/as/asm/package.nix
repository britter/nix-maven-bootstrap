# ASM (gitlab.ow2.org/asm/asm), the bytecode library sisu-inject uses for
# runtime class-space scanning.
#
# The core asm module is the bottom of ASM's stack — zero dependencies, no
# imports beyond java.* (asm-tree/commons/analysis/util depend ON it, and the
# Maven dist ships only core). Their Gradle build cross-compiles the core to
# Java-5 bytecode (major 49) with a legacy toolchain; modern javac's floor is
# --release 9 (@Deprecated(forRemoval) needs it), and upstream's own Gradle
# config says 11, so we build with javaRelease = 11 (major 55). The real jar
# has no module-info, no Automatic-Module-Name — only OSGi headers generated
# by their bnd build, which we don't reproduce.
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

  subdir = "asm";
  javaRelease = 11;

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "org.ow2.asm";
})
