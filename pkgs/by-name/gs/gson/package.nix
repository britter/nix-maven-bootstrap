# Gson (github.com/google/gson), 2.15.0.
#
# maven-resolver-spi compiles against it (GsonTypeAdapter wiring in
# DefaultChecksums/ChecksumDownloader metadata); pinned in resolver's root
# pom. Module `gson` of the gson-parent monorepo; the artifact's pom is
# gson/pom.xml.
#
# Not the zero-dep jar the roadmap inventory assumed: the pom keeps
# error_prone_annotations at compile scope and the sources import
# @CanIgnoreReturnValue (9 files) and @InlineMe (2) — source-built in this
# repo. It is absent from the released jar and marked resolution:=optional
# in its Import-Package (the annotations are CLASS-retained, so the runtime
# can do without), hence compileOnlyDependencies.
#
# GsonBuildConfig (src/main/java-templates) is generated upstream by the
# templating-maven-plugin with the project version; here the template is
# copied into build/generated-sources and substituted in preBuild.
# module-info.java (compiled into META-INF/versions/9 via ModiTect
# upstream) is never compiled by the builder. The bnd-generated OSGi
# manifest is not reproduced; the released jar carries no
# Automatic-Module-Name.
{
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

  subdir = "gson";

  compileOnlyDependencies = [ error-prone-annotations ];

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "com.google.code.gson";

  preBuild = ''
    install -Dm644 \
      gson/src/main/java-templates/com/google/gson/internal/GsonBuildConfig.java \
      build/generated-sources/com/google/gson/internal/GsonBuildConfig.java
    substituteInPlace build/generated-sources/com/google/gson/internal/GsonBuildConfig.java \
      --replace-fail 'public static final String VERSION = "''${project.version}"' \
        "public static final String VERSION = \"${finalAttrs.version}\""
  '';
})
