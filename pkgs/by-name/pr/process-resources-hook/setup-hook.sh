# Process-resources hook: substitutes ${placeholder} tokens in text resources
# under build/classes — maven's process-resources phase for a from-source
# build. maven-core's build.properties (org/apache/maven/messages/) carries
# raw ${buildNumber}/${project.version}/... placeholders; CLIReportingUtils
# (maven-embedder) reads it for the `mvn -version` banner, and maven's
# reduce() turns unfilled ${...} into nulls, so filtering is user-visible.
#
# Sourced automatically when `process-resources-hook` is listed in
# nativeBuildInputs. Configured via the resourceFilterVars environment
# variable (newline-separated name=value), which the builder marshals from
# the Nix attribute set of the same name.
#
# Requirements on the calling derivation:
#   - its buildPhase must copy resources into build/classes and run
#     `runHook postBuild` afterwards
#   - the jar must be packed from build/classes afterwards (installPhase)

processResourcesHook() {
    # iterate over the declared placeholders only; undeclared ${...} stays
    # untouched (maven filtering semantics)
    while IFS= read -r line; do
        [ -n "$line" ] || continue
        name="${line%%=*}"
        value="${line#*=}"

        # -F: the placeholder is a fixed string; -I: skip binary files — a
        # .class carrying the literal placeholder in its constant pool must
        # not be rewritten by a length-changing sed (constant-pool length
        # mismatch corrupts it)
        while IFS= read -r file; do
            sed -i "s/\${${name}}/${value}/g" "$file"
        done < <(grep -rlIF -- "\${${name}}" build/classes)
    done <<EOF
${resourceFilterVars:-}
EOF

    echo "process-resources hook: filtered \${...} placeholders in build/classes"
}

# Trailing separator: phase-string hooks appending to the same variable end
# up concatenated into ONE eval line — a bare append would make the next hook
# name an argument to this one instead of a second command
postBuild+=" processResourcesHook;"
