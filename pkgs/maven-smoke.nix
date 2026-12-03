# Smoke test for the overlay's drop-in contract: nixpkgs packages that call
# maven.buildMavenPackage, built against the source-built distribution. Their
# dependency fetch is a fixed-output derivation whose outputHash is the
# pinned mvnHash, so a build either resolves the exact artifact graph nixpkgs
# pinned or fails naming the artifacts that resolved differently.
#
# nixpkgs CI builds these fetch derivations with the binary maven under the
# same outputHash, so a substituted fetch would prove nothing — the fetch
# entries carry allowSubstitutes = false to force the local run.
#
# Small consumers build whole (the offline mvn run is exercised too); heavy
# ones stop at the fetchedMavenDeps FOD — the dependency resolution is the
# maven-sensitive part. jfmt-java builds through maven_4 with the binary
# maven 4 distribution: there, substitution is the test — the derivation
# must stay byte-identical to nixpkgs' own (the mkBuildMavenPackage
# passthrough guard).
#
#   nix build .#maven.passthru.tests.smoke-<name>
{ pkgs, overlay }:
let
  overlaid = pkgs.extend overlay;
in
{
  # Small consumers: the whole build runs the offline mvn too. The final
  # derivation is unique to this maven (its closure carries it), so it always
  # builds locally. The dependency fetch inside it is content-addressed by
  # mvnHash and nixpkgs CI already has it under the binary maven, so once
  # substituted it sits in the store and nix skips building it —
  # allowSubstitutes only stops fresh substitution, not an existing path;
  # the scratch-store command in the README is what runs the fetch locally.
  inherit (overlaid) cfr;
  h2 = overlaid.h2.fetchedMavenDeps.overrideAttrs (_: {
    allowSubstitutes = false;
  });
  checkstyle = overlaid.checkstyle.fetchedMavenDeps.overrideAttrs (_: {
    allowSubstitutes = false;
  });
}
