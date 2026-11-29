# JSR-341: Expression Language 3.0 API (javax.el).
#
# cdi-api 1.2 compiles against it: BeanManager exposes getELResolver and
# wrapExpressionFactory. Source is the UEL spec project's own repository at
# the javax.el-api-3.0.0 tag (the pom's scm is java.net SVN, mirrored to the
# javaee GitHub org); at that tag the repository root is the api module
# itself. Zero compile dependencies. The released jar carries no
# Automatic-Module-Name.
{
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage {
  pname = "javax.el-api";
  version = "3.0.0";

  src = fetchFromGitHub {
    owner = "javaee";
    repo = "el-spec";
    tag = "javax.el-api-3.0.0";
    hash = "sha256-+5StO3wCSwNMTKtILX4QU1F3WCMUQJUX/Oe9dBrFHAQ=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "javax.el";
}
