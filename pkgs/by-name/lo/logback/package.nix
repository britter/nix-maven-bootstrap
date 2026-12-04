# The Logback project (github.com/qos-ch/logback).
#
# Project derivation with the module jars under passthru.modules, like
# maven-resolver/slf4j; only logback-core is built here, logback-classic
# comes separately (it is what maven-embedder compiles against).
{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  fetchMavenArtifact,
  buildJavaPackage,
  maven-pom-hook,
  servlet-api,
}:
let
  janino = fetchMavenArtifact {
    groupId = "org.codehaus.janino";
    artifactId = "janino";
    version = "3.0.6";
    hash = "sha256-urc/H1jX04BxrjTcIDR3CRCdiAwL3doIh/gmZWt3gNs=";
  };
  commons-compiler = fetchMavenArtifact {
    groupId = "org.codehaus.janino";
    artifactId = "commons-compiler";
    version = "3.0.6";
    hash = "sha256-GQAGpjg98udbCSpacT4wzC9MVnMlUI3x07UsvjoUCoM=";
  };
  mail = fetchMavenArtifact {
    groupId = "javax.mail";
    artifactId = "mail";
    version = "1.4";
    hash = "sha256-loaPgiZOvZt9QfBNeMvoerddaKe7+O37gkFqq+m1S2w=";
  };
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "logback";
  version = "1.2.13";

  src = fetchFromGitHub {
    owner = "qos-ch";
    repo = "logback";
    tag = "v_${finalAttrs.version}";
    hash = "sha256-SX+2pbLyd4dQyt3DlEhfuz49BoZ+xZKvXG0bg4rbnKk=";
  };

  dontUnpack = true;
  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    ln -s ${finalAttrs.src} $out/src
  '';

  passthru.modules = {
    logback-core = buildJavaPackage {
      pname = "logback-core";
      inherit (finalAttrs) version;
      inherit (finalAttrs) src;
      sourceRoot = "${finalAttrs.src.name}/logback-core";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "ch.qos.logback";

      # logback 1.2 is dual-licensed EPL-1.0 or LGPL-2.1-only
      meta.license = [
        lib.licenses.epl10
        lib.licenses.lgpl21Only
      ];
      # Optional compile scope in the pom; the sources import janino
      # (JaninoEventEvaluatorBase, PropertyEvalScriptBuilder,
      # SSLParametersConfiguration), javax.mail (SMTPAppenderBase,
      # LoginAuthenticator) and javax.servlet
      # (ViewStatusMessagesServletBase). None of it ships in the maven
      # dist (logback is compile-only in maven-embedder), so these stay
      # binary compile-only pins. commons-compiler rides along: janino's
      # supertypes live in it, javac resolves them.
      compileOnlyDependencies = [
        janino
        commons-compiler
        mail
        servlet-api
      ];
      # The pom's optional jansi is never imported.
    };
  };

  meta = {
    description = "Logback project; module jars under passthru.modules";
    # logback 1.2 is dual-licensed EPL-1.0 or LGPL-2.1-only
    license = [
      lib.licenses.epl10
      lib.licenses.lgpl21Only
    ];
  };
})
