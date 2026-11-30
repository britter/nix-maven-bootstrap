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
