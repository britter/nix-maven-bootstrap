{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
  error-prone-annotations,
}:
buildJavaPackage (finalAttrs: {
  pname = "gson";
  version = "2.15.0";

  src = fetchFromGitHub {
    owner = "google";
    repo = "gson";
    tag = "gson-parent-${finalAttrs.version}";
    hash = "sha256-Z6Ciixpi415JzF96ZACH9YR2Aq15uS/oPz1TxhQGRUQ=";
  };

  sourceRoot = "${finalAttrs.src.name}/gson";

  # error_prone_annotations is compile scope in the pom, but the CLASS-retained
  # annotations are absent from the released jar — the runtime can do without
  compileOnlyDependencies = [ error-prone-annotations ];

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "com.google.code.gson";

  meta.license = lib.licenses.asl20;

  # GsonBuildConfig.java is generated upstream by templating-maven-plugin
  # with the project version
  preBuild = ''
    install -Dm644 \
      src/main/java-templates/com/google/gson/internal/GsonBuildConfig.java \
      build/generated-sources/com/google/gson/internal/GsonBuildConfig.java
    substituteInPlace build/generated-sources/com/google/gson/internal/GsonBuildConfig.java \
      --replace-fail 'public static final String VERSION = "''${project.version}"' \
        "public static final String VERSION = \"${finalAttrs.version}\""
  '';
})
