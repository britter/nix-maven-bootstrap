# JSR-250 Common Annotations, the jakarta.annotation artifactId (1.3.5).
#
# Same project as javax-annotation-api 1.3.2 (Java EE 8's javax.annotation),
# released under the jakarta annotation groupId while still shipping the
# javax.annotation classes — the jakarta package namespace starts at 2.0.
# Source is the project repository at the 1.3.5 tag (the pom's scm;
# eclipse-ee4j/common-annotations-api, now the jakartaee org), built from
# the api module. Zero compile dependencies. Maven's embedder declares it
# compile scope "required for classpath scanning of annotated components" —
# the annotation classes are runtime inputs of sisu's component scanning.
#
# Divergence from the released jar: the two doc-only package-info.java
# compile to package-info.class (the builder's -Xpkginfo:always) which the
# upstream bundle build filters out.
{
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage (finalAttrs: {
  pname = "jakarta.annotation-api";
  version = "1.3.5";

  src = fetchFromGitHub {
    owner = "jakartaee";
    repo = "common-annotations-api";
    tag = finalAttrs.version;
    hash = "sha256-fSe7sQaVO3d/gAn3ibGHh3pSMEogYPpwBQElUpjYWGA=";
  };

  subdir = "api";

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "jakarta.annotation";

  manifest."Automatic-Module-Name" = "java.annotation";
})
