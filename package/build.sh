#!/bin/bash
NAME=brain VERSION=0.1.0 REVISION=3
SUMMARY="The Brain Kit, a language model on this computer"
DESCRIPTION="Runs a language model on this computer's processor, offline, \
for Sente's programs. The command brain answers a question with a model."
LICENSE="MIT" COPYRIGHT="2026 Sente"
HOMEPAGE="https://getsente.io"
. "$(dirname "$0")/../lib.sh"

# Run on Haiku from sente-os/packages, which has lib.sh: this folder is its
# packages/brain, and this repository its src/brain. llama.cpp is linked in
# from ports/llama_cpp, built and installed first, so the package needs
# nothing else to run.
ocaml_libraries
opam exec -- dune build --profile release bin/brain.exe > "$WORK/build.log" 2>&1
mkdir -p "$STAGE$PREFIX/bin"
cp _build/default/bin/brain.exe "$STAGE$PREFIX/bin/brain"
chmod 755 "$STAGE$PREFIX/bin/brain"

create_package
