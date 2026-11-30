# Annotation processor setup hook: sets $annotationProcessorFlags for the
# build's javac invocation (see the package.nix header for the contract).
# Processors write generated resources through the Filer's CLASS_OUTPUT, so
# they land in build/classes and are packed into the jar like ordinary
# resources.

if [ -n "${annotationProcessorClasses:-}" ]; then
    # Nix list attributes arrive space-separated; javac -processor wants
    # comma-separated entrypoints.
    classes="${annotationProcessorClasses// /,}"

    # The processor jars are globbed to explicit store paths here: the
    # builder expands $annotationProcessorFlags unquoted, so the flags must
    # not contain wildcards or spaces (store paths have none).
    processorPath=""
    for dep in $annotationProcessorJars; do
        for jar in "$dep"/share/java/*; do
            [ -e "$jar" ] || continue
            processorPath="${processorPath:+$processorPath:}$jar"
        done
    done

    flags="-processor $classes"
    if [ -n "$processorPath" ]; then
        flags+=" -processorpath $processorPath"
    fi

    export annotationProcessorFlags="$flags"
    echo "annotation-processor hook: $flags"
fi
