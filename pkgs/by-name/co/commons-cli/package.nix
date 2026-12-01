{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage {
  pname = "commons-cli";
  version = "1.11.0";

  src = fetchFromGitHub {
    owner = "apache";
    repo = "commons-cli";
    tag = "rel/commons-cli-1.11.0";
    hash = "sha256-1cKgH08bQBxK4O9Pra6XFf+DiXeYLj6BYNYyrmbMPOs=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "commons-cli";

  meta.license = lib.licenses.asl20;

  manifest."Automatic-Module-Name" = "org.apache.commons.cli";
}
