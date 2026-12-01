{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage (_finalAttrs: {
  pname = "org.osgi.core";
  version = "5.0.0";

  src = fetchFromGitHub {
    owner = "osgi";
    repo = "osgi";
    tag = "r5-core-spec-final";
    hash = "sha256-GQDr6sym3KhQgzqdxifuN/n6nlPeVZccicxluUpjiHk=";

    # merge the per-package bnd projects into the Maven standard layout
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

  # the OSGi Alliance's API sources are released under the Apache license
  meta.license = lib.licenses.asl20;
})
