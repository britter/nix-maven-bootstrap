# Generic javac annotation-processing hook.
#
# Maven-style builds run annotation processors during compilation (sisu's
# component index, Lombok, AutoService, ...). The builder compiles with
# -proc:none by default to suppress *implicit* processor discovery; when this
# hook is active, the builder runs an explicit -processor/-processorpath pair
# instead, so exactly the declared processors run — and generated resources
# land in build/classes via the Filer's CLASS_OUTPUT, packed into the jar like
# ordinary resources.
#
# Sourced automatically when `annotation-processor-hook` is listed in
# nativeBuildInputs. Configured through environment variables, typically set
# as derivation attributes:
#
#   annotationProcessorClasses  list of processor entrypoint classes
#                               (comma-joined into javac -processor), e.g.
#                               [ "org.eclipse.sisu.space.SisuIndexAPT6" ]
#   annotationProcessorJars     list of derivations providing the processor
#                               classes and everything they load; their jars
#                               go on javac -processorpath ONLY — they are
#                               NOT added to the module's compile classpath
#                               (that is what lets a module without the
#                               processor project in its pom still produce an
#                               index, like upstream's build-plugin setup)
#
# Requirements on the calling derivation:
#   - its buildPhase must invoke javac honoring $annotationProcessorFlags
#     (the builder's default is -proc:none when the variable is unset)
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
    platforms = lib.platforms.unix;
  };
}
