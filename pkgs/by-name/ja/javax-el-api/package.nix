{
  lib,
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

  # CDDL-1.1 OR GPL-2.0-only with classpath exception, the JavaEE API license;
  # does not ship in the distribution (see javax-annotation-api)
  meta.license = {
    spdxId = "CDDL-1.1 OR GPL-2.0-only WITH Classpath-exception-2.0";
    fullName = "CDDL + GPLv2 with classpath exception";
  };
}
