# Setup hook substituting ${placeholder} tokens in text resources under
# build/classes (maven's process-resources phase).
#
#   resourceFilterVars  newline-separated name=value pairs; only declared
#                       placeholders are substituted, undeclared ${...} stays
#                       untouched (maven filtering semantics)
#
# Requires the calling derivation's buildPhase to copy resources into
# build/classes and run `runHook postBuild`; the jar is packed from
# build/classes afterwards.
{
  lib,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  pname = "filter-resources-hook";
  version = "1.0";

  dontUnpack = true;

  installPhase = ''
    mkdir -p $out/nix-support
    cp ${./setup-hook.sh} $out/nix-support/setup-hook
  '';

  meta = {
    description = "Setup hook substituting \${placeholder} tokens in text resources";
    license = lib.licenses.mit;
    platforms = lib.platforms.unix;
  };
}
