# Setup hook running explicit javac annotation processors (sisu component
# indexes, ...) instead of the builder's default -proc:none.
#
#   annotationProcessorClasses  processor entrypoint classes (javac -processor)
#   annotationProcessorJars     jars for javac -processorpath only — they are
#                               NOT added to the module's compile classpath
#
# Requires the calling derivation's buildPhase to invoke javac honoring
# $annotationProcessorFlags.
{
  lib,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  pname = "annotation-processor-hook";
  version = "1.0";

  dontUnpack = true;

  installPhase = ''
    mkdir -p $out/nix-support
    cp ${./setup-hook.sh} $out/nix-support/setup-hook
  '';

  meta = {
    description = "Generic setup hook running javac annotation processors during compilation";
    license = lib.licenses.mit;
    platforms = lib.platforms.unix;
  };
}
