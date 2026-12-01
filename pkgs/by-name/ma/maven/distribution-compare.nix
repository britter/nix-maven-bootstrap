# Compares this flake's maven distribution against upstream's binary
# tarball, directory by directory. Run with:
#
#   nix build .#maven.passthru.tests.distribution-compare
#
# Jars and .license files are compared by artifactId, not by filename: jar
# filenames carry versions that legitimately differ, and pnames can differ
# from upstream's artifactId (error_prone_annotations), so both sides are
# reduced to the artifactId space. Everything else (bin/, conf/, lib/ext/,
# the distribution root) is compared as a plain file listing.
{
  lib,
  stdenvNoCC,
  fetchurl,
  diffutils,
  maven,
  libJars,
  bootJar,
}:

let
  upstream = fetchurl {
    url = "https://archive.apache.org/dist/maven/maven-3/${maven.version}/binaries/apache-maven-${maven.version}-bin.tar.gz";
    hash = "sha256-i6ExIXlCQ+YE28pQQ59q5knOYCZ1oWcSlVb9UClHskk=";
  };

  # upstream artifactId of a distribution jar
  jarId = dep: dep.mavenArtifactId or dep.pname;

  # jar basename -> artifactId, tab-separated. The distribution's lib/ and
  # boot/ listings are resolved through this map, so an installed jar the
  # distribution does not declare shows up as an unresolved name.
  jarIdMap = lib.concatMapStringsSep "\n" (
    dep: "${jarId dep}\t${baseNameOf (lib.getJar dep)}"
  ) (libJars ++ [ bootJar ]);
in
stdenvNoCC.mkDerivation {
  name = "maven-${maven.version}-distribution-compare";

  nativeBuildInputs = [ diffutils ];

  dontUnpack = true;

  buildCommand = ''
    tar -xzf ${upstream}
    upstreamDir=apache-maven-${maven.version}

    cat > jar-id-map.tsv <<'EOF'
    ${jarIdMap}
    EOF

    fail=0

    compare() {
      if ! diff -u --label ours --label upstream "$1" "$2"; then
        fail=1
      fi
    }

    # artifact ids of a directory's jars (version suffix stripped from the
    # upstream filenames) and .license files. Upstream jar names are
    # <artifactId>-<version>.jar; no artifactId in the distribution embeds
    # a -<digit> segment, so stripping from the first one is exact.
    ids_from_dist() (
      local f base id
      for f in "$1"/*.jar "$1"/*.license; do
        [ -e "$f" ] || continue
        base=$(basename "$f")
        case "$base" in
          *.license) printf '%s\n' "''${base%.license}" ;;
          *.jar)
            id=$(awk -F '\t' -v jar="$base" '$2 == jar { print $1 }' jar-id-map.tsv)
            if [ -z "$id" ]; then
              echo "distribution-compare: no artifactId for $base" >&2
              printf 'UNRESOLVED:%s\n' "$base"
            else
              printf '%s\n' "$id"
            fi ;;
        esac
      done | sort
    )

    ids_from_upstream() (
      local f base
      for f in "$1"/*.jar "$1"/*.license; do
        [ -e "$f" ] || continue
        base=$(basename "$f")
        case "$base" in
          *.license) printf '%s\n' "''${base%.license}" ;;
          *.jar) printf '%s\n' "''${base%.jar}" | sed -E 's/-[0-9].*$//' ;;
        esac
      done | sort
    )

    file_list() {
      find "$1" -type f -printf '%P\n' | sort
    }

    echo '--- lib/ (jars and .license files, by artifactId)'
    compare \
      <(ids_from_dist ${maven}/maven/lib) \
      <(ids_from_upstream "$upstreamDir/lib")

    echo '--- boot/ (jars and .license files, by artifactId)'
    compare \
      <(ids_from_dist ${maven}/maven/boot) \
      <(ids_from_upstream "$upstreamDir/boot")

    # bin/: upstream's Windows launchers and the YourKit profiling script
    # are deliberately not shipped
    echo '--- bin/'
    compare \
      <(file_list ${maven}/maven/bin) \
      <(file_list "$upstreamDir/bin" | grep -vxE 'mvn\.cmd|mvnDebug\.cmd|mvnyjp')

    echo '--- conf/'
    compare <(file_list ${maven}/maven/conf) <(file_list "$upstreamDir/conf")

    echo '--- lib/ext/'
    compare <(file_list ${maven}/maven/lib/ext) <(file_list "$upstreamDir/lib/ext")

    echo '--- distribution root'
    compare \
      <(find ${maven}/maven -maxdepth 1 -type f -printf '%f\n' | sort) \
      <(find "$upstreamDir" -maxdepth 1 -type f -printf '%f\n' | sort)

    if [ "$fail" -ne 0 ]; then
      echo 'distribution-compare: the distribution differs from upstream' >&2
      exit 1
    fi

    echo "distribution-compare: distribution matches apache-maven-${maven.version}-bin.tar.gz" >&2
    mkdir -p $out
  '';
}
