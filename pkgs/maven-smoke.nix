# Smoke test for the overlay's drop-in contract: nixpkgs packages that call
# maven.buildMavenPackage, built against the source-built distribution. A build
# either resolves the exact artifact graph nixpkgs pinned or fails naming the
# artifacts that resolved differently.
#
#   nix build .#maven.passthru.tests.smoke-<name>
{ pkgs, overlay }:
let
  overlaid = pkgs.extend overlay;
in
{
  # Whole builds: the offline mvn run included. Their final derivation is
  # unique to this maven, so they always build locally.
  inherit (overlaid)
    cfr
    jol
    secp256k1-jdk
    sqlline
    zxing
    ;

  # Heavy consumers stop at the fetchedMavenDeps FOD, the maven-sensitive
  # part. allowSubstitutes = false: nixpkgs CI has the same outputHash under
  # the binary maven, so a substituted fetch would prove nothing.
  h2 = overlaid.h2.fetchedMavenDeps.overrideAttrs (_: {
    allowSubstitutes = false;
  });
  checkstyle = overlaid.checkstyle.fetchedMavenDeps.overrideAttrs (_: {
    allowSubstitutes = false;
  });
  mariadb-connector-java = overlaid.mariadb-connector-java.fetchedMavenDeps.overrideAttrs (_: {
    allowSubstitutes = false;
  });
}
