# Modello setup hook: runs the ModelloCli generators for every .mdo model
# before the build phase, so the build can compile the generated sources.
#
# Sourced automatically when `modello` is listed in nativeBuildInputs.
# Configured through environment variables, typically set as derivation
# attributes. List attributes become space-separated words in the builder
# environment:
#
#   modelloModels     list of .mdo model file paths
#                     (default: src/main/mdo/*.mdo when that directory exists)
#   modelloVersion    model version passed as --version; required. This is the
#                     <version> inside the module's modello-maven-plugin
#                     <configuration> in its pom.xml (NOT the modello plugin
#                     version), e.g. 4.0.0 for maven-model, 1.3.0 for
#                     maven-settings.
#   modelloTypes      list of generator ids
#                     (default: [ "java" "xpp3-reader" "xpp3-writer" ])
#   modelloOutputDir  directory for generated sources
#                     (default: build/generated-sources)
#   modelloEncoding   output encoding (default: UTF-8)
#
# Requirements on the calling derivation:
#   - its buildPhase must run `runHook preBuild` before compiling
#   - it must pick up sources from the output directory (modelloOutputDir)

modelloGenerate() {
    local model
    local outputDir="${modelloOutputDir-build/generated-sources}"
    local types="${modelloTypes:-java xpp3-reader xpp3-writer}"

    # Nix list attributes arrive space-separated; ModelloCli wants --type
    # entries comma-separated.
    types="${types// /,}"

    if [ -n "${modelloModels:-}" ]; then
        set -- $modelloModels
    elif [ -d src/main/mdo ]; then
        set -- src/main/mdo/*.mdo
    else
        return 0
    fi

    if [ ! -e "$1" ]; then
        echo "modello hook: no .mdo models found" >&2
        return 0
    fi

    if [ -z "${modelloVersion-}" ]; then
        echo "modello hook: modelloVersion is required but not set" >&2
        return 1
    fi

    mkdir -p "$outputDir"

    for model in "$@"; do
        echo "modello hook: generating $types for $model (version $modelloVersion) -> $outputDir"
        modello \
            --model "$model" \
            --type "$types" \
            --dir "$outputDir" \
            --version "$modelloVersion" \
            --encoding "${modelloEncoding-UTF-8}"
    done
}

preBuild+="modelloGenerate"
