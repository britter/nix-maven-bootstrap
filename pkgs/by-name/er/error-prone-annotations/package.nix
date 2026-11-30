# Error Prone annotations (github.com/google/error-prone), 2.50.0.
#
# Annotations-only jar (com.google.errorprone.annotations): the artifact
# is error_prone_annotations, module `annotations` of the error-prone
# monorepo. gson's main sources import @CanIgnoreReturnValue and @InlineMe
# from it; guava and guice use it as well (later conversion tiers). junit
# is the pom's only dependency, test scope — zero compile deps.
#
# The released jar is a multi-release jar (module-info compiled at release
# 9 into META-INF/versions/9); the builder skips module-info.java, the
# manifest prefill carries Multi-Release: true. Per the module's bnd
# config it must NOT have an Automatic-Module-Name.
#
# pname normalizes the underscore artifactId to dashes, like javax-inject
# does for javax.inject.
{
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage {
  pname = "error-prone-annotations";
  version = "2.50.0";

  src = fetchFromGitHub {
    owner = "google";
    repo = "error-prone";
    tag = "v2.50.0";
    hash = "sha256-0ZlVJWTQy/bW3Iz3bo/gU9mgt0t4d8la6XbhYgM4Uy8=";
  };

  subdir = "annotations";

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "com.google.errorprone";
}
