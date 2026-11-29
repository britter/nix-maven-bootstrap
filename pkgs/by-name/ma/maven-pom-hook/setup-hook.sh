# Maven POM metadata hook: writes META-INF/maven/<groupId>/<artifactId>/
# pom.properties (the file maven's runtime reads for its own version, e.g.
# DefaultRuntimeInformation) and copies the module's pom.xml next to it,
# exactly as maven-jar-plugin does for upstream jars.
#
# Sourced automatically when `maven-pom-hook` is listed in nativeBuildInputs.
# Configured through an environment variable, typically set as a derivation
# attribute:
#
#   mavenGroupId   the module's Maven groupId; artifactId and version are
#                  taken from the derivation's pname and version. Required:
#                  the hook fails the build when it is unset.
#
# Requirements on the calling derivation:
#   - its buildPhase must populate build/classes (created if absent) and run
#     `runHook postBuild`
#   - the jar must be packed from build/classes afterwards (installPhase)

mavenPomHook() {
    if [ -z "${mavenGroupId:-}" ]; then
        echo "maven-pom-hook: mavenGroupId is not set (module ${pname} ${version})" >&2
        return 1
    fi

    # absent when nothing was compiled; create it so the metadata lands and
    # the jar step has a directory to pack from
    mkdir -p build/classes

    local dir="build/classes/META-INF/maven/$mavenGroupId/${pname}"
    mkdir -p "$dir"

    # key order matches upstream's maven-jar-plugin output (alphabetical)
    cat > "$dir/pom.properties" <<EOF
artifactId=${pname}
groupId=$mavenGroupId
version=$version
EOF

    # upstream jars embed the module's own pom.xml alongside
    local pom="${subdir:+$subdir/}pom.xml"
    if [ -f "$pom" ]; then
        cp "$pom" "$dir/pom.xml"
    fi

    echo "maven-pom hook: $dir/pom.properties"
}

# Trailing separator: phase-string hooks appending to the same variable end
# up concatenated into ONE eval line — a bare append would make the next hook
# name an argument to this one instead of a second command
postBuild+=" mavenPomHook;"
