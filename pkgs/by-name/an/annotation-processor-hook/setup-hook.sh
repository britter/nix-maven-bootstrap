# Annotation processor setup hook: configures javac to run explicit
# annotation processors during the build's main compilation (replacing the
# builder's default -proc:none).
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
#
# Requirements on the calling derivation:
#   - its buildPhase must invoke javac honoring $annotationProcessorFlags
#     (the builder's default is -proc:none when the variable is unset)
#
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
