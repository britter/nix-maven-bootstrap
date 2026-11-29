# JSR-330: javax.inject (github.com/javax-inject/javax-inject).
#
# Six classes, zero dependencies. The repo predates the Maven standard
# layout: the java root is src/ itself, hence mainSourcesDir. The released
# jar (2009) carries neither a manifest nor an Automatic-Module-Name.
{
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage (finalAttrs: {
  pname = "javax.inject";
  version = "1";

  src = fetchFromGitHub {
    owner = "javax-inject";
    repo = "javax-inject";
    tag = finalAttrs.version;
    hash = "sha256-/cgR2LZVRO5cFf5Os4SU1LDYR+IzMmaNizLMPS2gV+c=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "javax.inject";

  mainSourcesDir = "src";
})
