{
  lib,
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

  # CDDL-1.1 OR GPL-2.0-only with classpath exception, the JavaEE API license;
  # does not ship in the distribution (see javax-annotation-api)
  meta.license = {
    spdxId = "CDDL-1.1 OR GPL-2.0-only WITH Classpath-exception-2.0";
    fullName = "CDDL + GPLv2 with classpath exception";
  };
}
