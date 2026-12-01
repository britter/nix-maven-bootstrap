# No git source exists for servlet-api 2.5 (the API predates the GitHub
# move); the sources jar Maven Central publishes for the artifact is the
# JSR-154 expert group's own source archive, compiled here instead of the
# binary jar.
{
  lib,
  fetchzip,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage (finalAttrs: {
  pname = "servlet-api";
  version = "2.5";

  # two top-level entries: no single root to strip; extension "zip" because
  # the unzip hook only knows .zip
  src = fetchzip {
    url = "https://repo1.maven.org/maven2/javax/servlet/servlet-api/${finalAttrs.version}/servlet-api-${finalAttrs.version}-sources.jar";
    extension = "zip";
    stripRoot = false;
    hash = "sha256-9PmhRd7C+bnmhXsj/up4RCYrMWqmxedjUB7cjOEwobg=";

    # the 2006 sources predate the Maven standard layout: re-layout sources,
    # message resources and the dtd/ schemas
    postFetch = ''
      cd $out
      mkdir -p src/main/java src/main/resources/javax/servlet/resources
      find javax -name '*.properties' -exec cp --parents {} src/main/resources/ \;
      find javax -name '*.properties' -delete
      find javax -type f ! -name '*.java' -delete
      mv javax src/main/java/javax
      mv dtd/* src/main/resources/javax/servlet/resources/
    '';
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "javax.servlet";

  # the 2.5 sources are the JSR-154 expert group's Tomcat-derived servlet
  # sources, distributed under the Apache license
  meta.license = lib.licenses.asl20;
})
