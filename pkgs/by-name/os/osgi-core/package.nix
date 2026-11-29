# OSGi Core API, release 5 (org.osgi.framework and friends).
#
# Source is the OSGi Alliance's own build repository at the R5 core spec
# final tag — the state org.osgi.core 5.0.0 was built from. That build is
# bnd with one project per spec package; the released jar aggregates eight
# of them. Only the API classes are compiled: no OSGi bundle manifest
# headers are generated (Bundle-SymbolicName etc.), which nothing here
# needs — consumers use the jar compile-time only. The released jar (2012)
# carries no Automatic-Module-Name.
{
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage (finalAttrs: {
  pname = "org.osgi.core";
  version = "5.0.0";

  src = fetchFromGitHub {
    owner = "osgi";
    repo = "osgi";
    tag = "r5-core-spec-final";
    hash = "sha256-GQDr6sym3KhQgzqdxifuN/n6nlPeVZccicxluUpjiHk=";

    # Merge the eight per-package bnd projects into the Maven standard
    # layout this builder expects. The projects are the packages of the
    # org.osgi.core jar: org.osgi.framework (with its hooks, launch,
    # startlevel, wiring and namespace subpackages), org.osgi.resource,
    # four org.osgi.service.* packages and org.osgi.util.tracker.
    postFetch = ''
      cd $out
      mkdir -p src/main/java
      for project in \
        org.osgi.framework \
        org.osgi.resource \
        org.osgi.service.condpermadmin \
        org.osgi.service.packageadmin \
        org.osgi.service.permissionadmin \
        org.osgi.service.startlevel \
        org.osgi.service.url \
        org.osgi.util.tracker \
      ; do
        cp -r $project/src/* src/main/java/
      done
    '';
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "org.osgi";
})
