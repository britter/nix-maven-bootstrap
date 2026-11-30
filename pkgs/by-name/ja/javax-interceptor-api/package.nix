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
