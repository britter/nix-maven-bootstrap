# JSR-154: Servlet 2.5 API (javax.servlet).
#
# No git source exists for 2.5: the API predates the GitHub move — java.net
# SVN is gone, jakartaee/servlet starts at the EE4J 4.x import, Tomcat's git
# mirror starts at 7. The sources jar Maven Central publishes for the
# artifact is the JSR-154 expert group's own source archive for exactly this
# version, so it is fetched and compiled instead of the binary jar — the same
# origin fetchMavenArtifact uses, minus the downloaded bytecode. The released
# jar (2006) carries no Automatic-Module-Name.
{
  fetchzip,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage (finalAttrs: {
  pname = "servlet-api";
  version = "2.5";

  # fetchzip unpacks to a source tree (the builder's src must be a tree).
  # stdenv picks the unpacker by extension and the unzip hook only knows
  # .zip; the archive has two top-level entries, so there is no single root
  # to strip.
  src = fetchzip {
    url = "https://repo1.maven.org/maven2/javax/servlet/servlet-api/${finalAttrs.version}/servlet-api-${finalAttrs.version}-sources.jar";
    extension = "zip";
    stripRoot = false;
    hash = "sha256-9PmhRd7C+bnmhXsj/up4RCYrMWqmxedjUB7cjOEwobg=";

    # The 2006 sources predate the Maven standard layout: sources and their
    # LocalStrings message resources sit side by side under javax/, and the
    # web-app schemas (dtd/) ship in the binary jar as
    # javax/servlet/resources/. Re-layout into the standard layout.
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
})
