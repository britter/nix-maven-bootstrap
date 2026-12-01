# plexus-utils 4.x, kept alongside 3.6.4 the way slf4j 1.x/2.x are: Modello
# 2.10.0 pins 4.1.0 (its root pom), while the maven 3.10.2 graph builds
# against 3.6.4 — the xml classes this version's deprecated factories import
# moved out of plexus-utils into plexus-xml.
{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
  plexus-xml,
}:
buildJavaPackage {
  pname = "plexus-utils";
  version = "4.1.0";

  src = fetchFromGitHub {
    owner = "codehaus-plexus";
    repo = "plexus-utils";
    tag = "plexus-utils-4.1.0";
    hash = "sha256-AMvXAXEceH+2QJMmFc8gQlZ9lqCD5hI3jun9qQaiXxg=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "org.codehaus.plexus";

  # optional in the pom: only the deprecated Reader/WriterFactory
  # newXmlReader/newWriter methods import it; compile-only, consumers bring
  # their own (or do without — no source-built consumer declares these)
  compileOnlyDependencies = [ plexus-xml ];

  meta.license = lib.licenses.asl20;

  manifest."Automatic-Module-Name" = "org.codehaus.plexus.util";
}
