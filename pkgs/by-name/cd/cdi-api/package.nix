{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
  javax-el-api,
  javax-inject,
  javax-interceptor-api,
}:
buildJavaPackage (finalAttrs: {
  pname = "cdi-api";
  version = "1.2";

  src = fetchFromGitHub {
    owner = "cdi-spec";
    repo = "cdi";
    tag = finalAttrs.version;
    hash = "sha256-tncTXdEL2wL3tKSOZirWHT3TKNu0rFEYeTyLr5aZb44=";
  };

  subdir = "api";

  # compile scope in the api pom, via weld-parent dependencyManagement
  compileDependencies = [
    javax-el-api
    javax-inject
    javax-interceptor-api
  ];

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "javax.enterprise";

  meta.license = lib.licenses.asl20;
})
