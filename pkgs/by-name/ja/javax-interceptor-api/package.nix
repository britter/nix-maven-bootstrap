# JSR-318: Common Annotations for interceptors (javax.interceptor) —
# @AroundInvoke, @InterceptorBinding, InvocationContext.
#
# cdi-api 1.2 compiles against it (its spi Interceptor and the
# @InterceptorBinding meta-annotation). Source is the interceptor spec
# project's own repository at the 1.2 tag (the pom's scm is java.net SVN,
# mirrored to the javaee GitHub org). Zero compile dependencies. The
# released jar carries no Automatic-Module-Name.
{
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage {
  pname = "javax.interceptor-api";
  version = "1.2";

  src = fetchFromGitHub {
    owner = "javaee";
    repo = "javax.interceptor";
    tag = "1.2";
    hash = "sha256-Gu1FOzXmi1rAGp4+EvfkTX+RRY8SxMFp7L9jnrkpGEA=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "javax.interceptor";
}
