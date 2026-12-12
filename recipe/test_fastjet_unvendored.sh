#!/usr/bin/env bash
# Fail if libDelphes defines FastJet symbols itself instead of importing them
# from the FastJet shared libraries. A second definition of the fastjet::
# symbols in libDelphes clashes with fastjet-cxx in the same process.
# c.f. https://github.com/conda-forge/delphes-feedstock/issues/20
set -euo pipefail

if [[ "$(uname)" == "Darwin" ]]; then
    lib="${PREFIX}/lib/libDelphes.dylib"
    # llvm-nm prints nothing for Mach-O files with --dynamic
    dynamic=""
else
    lib="${PREFIX}/lib/libDelphes.so"
    # the dynamic symbol table is what the loader uses, and it survives stripping
    dynamic="--dynamic"
fi

# Mangled names of everything in namespace fastjet, e.g. _ZN7fastjet9PseudoJetC1Ev
# (Mach-O adds a leading underscore). Does not match symbols that only take
# FastJet types as arguments, e.g. _ZN9PuppiAlgo3addERKN7fastjet9PseudoJetERKdj
# For Mach-O files llvm-nm --undefined-only prints only the name on each line
fastjet_symbols='(^| )_?_Z[A-Z]*7fastjet'

# Weak definitions are excluded: they are inline functions and templates from
# the FastJet headers, which every library that uses FastJet contains
defined="$(llvm-nm ${dynamic} --defined-only --extern-only --no-weak "${lib}")"

# Guard against a symbol listing that is empty for another reason
grep -q 'FastJetFinder' <<< "${defined}"

if grep -E "${fastjet_symbols}" <<< "${defined}"; then
    echo "ERROR: ${lib} defines the FastJet symbols listed above" >&2
    exit 1
fi

# libDelphes must import FastJet symbols instead. Not piped into grep -q, which
# would end llvm-nm with SIGPIPE and fail the script under pipefail
undefined="$(llvm-nm ${dynamic} --undefined-only "${lib}")"
grep -q -E "${fastjet_symbols}" <<< "${undefined}"
