{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
  httpclient,
  httpcore,
  jcl-over-slf4j,
  plexus-utils,
  slf4j-api,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "wagon";
  version = "3.5.3";

  src = fetchFromGitHub {
    owner = "apache";
    repo = "maven-wagon";
    tag = "wagon-${finalAttrs.version}";
    hash = "sha256-K/VvMXOijLg6XZt2sB249A8WvA8NPlGAPXBsuf3EnIw=";
  };

  dontUnpack = true;
  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    ln -s ${finalAttrs.src} $out/src
  '';

  passthru.modules = {
    wagon-provider-api = buildJavaPackage {
      pname = "wagon-provider-api";
      inherit (finalAttrs) version;
      inherit (finalAttrs) src;
      sourceRoot = "${finalAttrs.src.name}/wagon-provider-api";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven.wagon";
      meta.license = lib.licenses.asl20;
      compileDependencies = [ plexus-utils ];
    };

    wagon-file = buildJavaPackage {
      pname = "wagon-file";
      inherit (finalAttrs) version;
      inherit (finalAttrs) src;
      sourceRoot = "${finalAttrs.src.name}/wagon-providers/wagon-file";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven.wagon";
      meta.license = lib.licenses.asl20;
      compileDependencies = [
        finalAttrs.passthru.modules.wagon-provider-api
        plexus-utils
      ];
      # FileWagon carries its Plexus component descriptor as a @plexus.component
      # javadoc tag, turned into META-INF/plexus/components.xml by the
      # plexus-component-metadata plugin; write the descriptor the dist jar
      # carries, verbatim — including the CRLF line endings the plugin's
      # jdom2 writer emits
      postBuild = ''
        mkdir -p build/classes/META-INF/plexus
        cat > build/classes/META-INF/plexus/components.xml <<'EOF'
        <?xml version="1.0" encoding="UTF-8"?>
        <component-set>
          <components>
            <component>
              <role>org.apache.maven.wagon.Wagon</role>
              <role-hint>file</role-hint>
              <implementation>org.apache.maven.wagon.providers.file.FileWagon</implementation>
              <instantiation-strategy>per-lookup</instantiation-strategy>
              <description>Wagon Provider for Local File System</description>
              <isolated-realm>false</isolated-realm>
            </component>
          </components>
        </component-set>
        EOF
        sed -i 's/$/\r/' build/classes/META-INF/plexus/components.xml
      '';
    };

    wagon-http-shared = buildJavaPackage {
      pname = "wagon-http-shared";
      inherit (finalAttrs) version;
      inherit (finalAttrs) src;
      sourceRoot = "${finalAttrs.src.name}/wagon-providers/wagon-http-shared";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven.wagon";
      meta.license = lib.licenses.asl20;
      # the pom's slf4j-simple pin is imported by no main source;
      # wagon-provider-api comes from the parent pom's dependency section
      compileDependencies = [
        finalAttrs.passthru.modules.wagon-provider-api
        httpclient
        httpcore
        plexus-utils
        slf4j-api
      ];
    };

    # the dist's jar is the thin variant: no shading step. The pom's
    # slf4j-api is test scope and its slf4j-simple compile pin is imported by
    # no main source; the Plexus descriptors for role-hints http and https
    # ship as checked-in resources
    wagon-http = buildJavaPackage {
      pname = "wagon-http";
      inherit (finalAttrs) version;
      inherit (finalAttrs) src;
      sourceRoot = "${finalAttrs.src.name}/wagon-providers/wagon-http";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.apache.maven.wagon";
      meta.license = lib.licenses.asl20;
      compileDependencies = [
        finalAttrs.passthru.modules.wagon-http-shared
        finalAttrs.passthru.modules.wagon-provider-api
        httpclient
      ];
      runtimeDependencies = [ jcl-over-slf4j ];
      # the checked-in descriptor resource carries an ASF license header the
      # plexus-component-metadata output in the release jar does not have, and
      # the generated file is CRLF; overwrite the copied resource with the
      # bytes the release jar carries
      postBuild = ''
        cat > build/classes/META-INF/plexus/components.xml <<'EOF'
        <?xml version="1.0" encoding="UTF-8"?>
        <component-set>
            <components>
              <component>
                <role>org.apache.maven.wagon.Wagon</role>
                <role-hint>http</role-hint>
                <implementation>org.apache.maven.wagon.providers.http.HttpWagon</implementation>
                <instantiation-strategy>per-lookup</instantiation-strategy>
              </component>
              <component>
                <role>org.apache.maven.wagon.Wagon</role>
                <role-hint>https</role-hint>
                <implementation>org.apache.maven.wagon.providers.http.HttpWagon</implementation>
                <instantiation-strategy>per-lookup</instantiation-strategy>
              </component>
            </components>
        </component-set>
        EOF
        sed -i 's/$/\r/' build/classes/META-INF/plexus/components.xml
      '';
    };
  };

  meta = {
    description = "Apache Maven Wagon project; module jars under passthru.modules";
    license = lib.licenses.asl20;
  };
})
