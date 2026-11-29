# Process-resources setup hook: substitutes ${placeholder} tokens in text
# resources (maven's process-resources phase), after the resources have been
# copied into build/classes and before the jar is packed.
#
# Sourced automatically when `process-resources-hook` is listed in
# nativeBuildInputs. Configured through an environment variable, typically
# marshaled from a derivation attribute by the builder:
#
#   resourceFilterVars   newline-separated name=value pairs; each name is a
#                        ${name} placeholder replaced by value in the resource
#                        files. Only declared placeholders are substituted —
#                        undeclared ${...} stays untouched (maven filtering
#                        semantics).
#
# Requirements on the calling derivation:
#   - its buildPhase must copy resources into build/classes and run
#     `runHook postBuild` afterwards
#   - the jar must be packed from build/classes afterwards (installPhase)
{
  lib,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  pname = "process-resources-hook";
  version = "1.0";

  dontUnpack = true;

  installPhase = ''
    mkdir -p $out/nix-support
    cp ${./setup-hook.sh} $out/nix-support/setup-hook
  '';

  meta = {
    description = "Setup hook substituting \${placeholder} tokens in text resources";
    platforms = lib.platforms.unix;
  };
}
