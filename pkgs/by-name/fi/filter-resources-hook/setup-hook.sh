# Filter-resources hook: substitutes ${placeholder} tokens in text resources
# under build/classes (see the package.nix header for the contract).

filterResourcesHook() {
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

    echo "filter-resources hook: filtered \${...} placeholders in build/classes"
}

# Trailing separator: phase-string hooks appending to the same variable end
# up concatenated into ONE eval line — a bare append would make the next hook
# name an argument to this one instead of a second command
postBuild+=" filterResourcesHook;"
