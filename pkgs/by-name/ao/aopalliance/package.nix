# No upstream git exists for aopalliance 1.0 (a 2004 codehaus-era API); the
# sources jar Maven Central publishes for the artifact is the only source,
# compiled here instead of the binary jar — the servlet-api precedent in
# Known compromises.
{
  lib,
  fetchzip,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage (finalAttrs: {
  pname = "aopalliance";
  version = "1.0";

  # two top-level entries: no single root to strip; extension "zip" because
  # the unzip hook only knows .zip
  src = fetchzip {
    url = "https://repo1.maven.org/maven2/aopalliance/aopalliance/${finalAttrs.version}/aopalliance-${finalAttrs.version}-sources.jar";
    extension = "zip";
    stripRoot = false;
    hash = "sha256-VbnTCwM9uUjyDmam03PPYMmzP4a66WRjvK3QVGlmVfs=";

    # the released jar carries only the aop and intercept packages: the
    # instrument/ and reflect/ packages and intercept's FieldAccess and
    # FieldInterceptor were never compiled into it — drop them so the build
    # matches the artifact, drop the javadoc stubs, and re-layout into the
    # Maven standard layout
    postFetch = ''
      cd $out
      rm -r org/aopalliance/instrument org/aopalliance/reflect
      rm org/aopalliance/intercept/FieldAccess.java org/aopalliance/intercept/FieldInterceptor.java
      find org -type f ! -name '*.java' -delete
      mkdir -p src/main/java
      mv org src/main/java/org
    '';
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "aopalliance";

  # the API has no formal license; upstream's rendered distribution ships a
  # "Public Domain" text for it (appended-resources/licenses/Public-Domain.txt)
  meta.license = lib.licenses.publicDomain;
})
