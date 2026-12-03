# Plexus component metadata hook: generates the module's
# META-INF/plexus/components.xml from the Plexus @Component annotations on
# the compiled classes — the descriptor that
# plexus-component-metadata:generate-metadata produces for upstream's jars.
# Runs in postBuild (compile done, jar not packed), like upstream's
# PROCESS_CLASSES phase.
#
# Sourced automatically when `plexus-metadata-generator` is listed in
# nativeBuildInputs. Configured through environment variables, typically set
# as derivation attributes. List attributes become space-separated words in
# the builder environment:
#
#   plexusMetadataClasspath  list of dependency packages whose share/java/*
#                            jars the generator may load: the module's
#                            classes' role types and superclasses are
#                            materialized against them. Set it to the
#                            module's compileDependencies. Required — the
#                            hook is inert without it.
#   plexusMetadataOutput     output file
#                            (default: build/classes/META-INF/plexus/components.xml)
#   plexusMetadataClasses    classes directory (default: build/classes)
#   plexusMetadataSources    list of source roots for the javadoc-tag
#                            extractor
#                            (default: <subdir>/src/main/java when it exists)
#   plexusMetadataStaticDescriptors
#                            directory of hand-written descriptor fragments
#                            merged into the output
#                            (default: <subdir>/src/main/resources/META-INF/plexus,
#                            the mojo's default — passed even when absent,
#                            which routes the output through the generator's
#                            merge path: the writer upstream's jars carry)
#   plexusMetadataEncoding   source encoding (default: UTF-8)

plexusMetadataGenerate() {
    if [ -z "${plexusMetadataClasspath:-}" ]; then
        return 0
    fi

    local classes="${plexusMetadataClasses-build/classes}"
    local output="${plexusMetadataOutput-build/classes/META-INF/plexus/components.xml}"

    # The gleaner reads the component classes themselves through the
    # generator's URLClassLoader, and Maven's compile classpath carries the
    # module's own output directory first — mirror that. The dependency jars
    # are globbed to explicit paths: URLClassLoader does not expand wildcards.
    local cp="$classes"
    local dep jar
    for dep in $plexusMetadataClasspath; do
        for jar in "$dep"/share/java/*; do
            [ -e "$jar" ] || continue
            cp="$cp:$jar"
        done
    done

    local sourceArgs=()
    local sources="${plexusMetadataSources:-}"
    if [ -z "$sources" ] && [ -d "${subdir:+$subdir/}src/main/java" ]; then
        sources="${subdir:+$subdir/}src/main/java"
    fi
    local src
    for src in $sources; do
        sourceArgs+=(--source-dir "$src")
    done

    local staticDir="${plexusMetadataStaticDescriptors:-${subdir:+$subdir/}src/main/resources/META-INF/plexus}"

    mkdir -p "$(dirname "$output")"

    echo "plexus-metadata hook: generating $output"
    plexus-metadata-generator \
        --classes "$classes" \
        --classpath "$cp" \
        --output "$output" \
        --static-descriptors "$staticDir" \
        --encoding "${plexusMetadataEncoding-UTF-8}" \
        "${sourceArgs[@]+"${sourceArgs[@]}"}"
}

# Trailing separator: phase-string hooks appending to the same variable end
# up concatenated into ONE eval line — a bare append would make the next hook
# name an argument to this one instead of a second command
postBuild+=" plexusMetadataGenerate;"
