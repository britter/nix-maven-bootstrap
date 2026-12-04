# Maven POM metadata hook: writes META-INF/maven/<groupId>/<artifactId>/
# pom.properties and copies the module's pom.xml next to it (see the
# package.nix header for the contract).

mavenPomHook() {
    if [ -z "${mavenGroupId:-}" ]; then
        echo "maven-pom-hook: mavenGroupId is not set (module ${pname} ${version})" >&2
        return 1
    fi

    # absent when nothing was compiled; create it so the metadata lands and
    # the jar step has a directory to pack from
    mkdir -p build/classes

    local artifactId="${mavenArtifactId:-$pname}"
    local dir="build/classes/META-INF/maven/$mavenGroupId/$artifactId"
    mkdir -p "$dir"

    # key order matches upstream's maven-jar-plugin output (alphabetical)
    cat > "$dir/pom.properties" <<EOF
artifactId=${artifactId}
groupId=$mavenGroupId
version=$version
EOF

    # upstream jars embed the module's own pom.xml alongside (the phases run
    # inside sourceRoot, so the pom sits in the working directory)
    local pom="pom.xml"
    if [ -f "$pom" ]; then
        cp "$pom" "$dir/pom.xml"
    fi

    echo "maven-pom hook: $dir/pom.properties"
}

# Trailing separator: phase-string hooks appending to the same variable end
# up concatenated into ONE eval line — a bare append would make the next hook
# name an argument to this one instead of a second command
postBuild+=" mavenPomHook;"
