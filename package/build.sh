#!/bin/bash
NAME=boffin VERSION=0.1.0 REVISION=54
SUMMARY="The Boffin Kit, a language model on this computer"
DESCRIPTION="Runs a language model on this computer's processor, offline, \
for Sente's programs. Boffin, its window, chats with a model; the command \
boffin asks its service, which answers every program."
CATEGORIES="systemandutilities"
LICENSE="MIT" COPYRIGHT="2026 Sente"
HOMEPAGE="https://getsente.io"
. "$(dirname "$0")/../lib.sh"

# Run from sente-os/packages, which has lib.sh: this folder is its
# packages/boffin, and this repository its src/boffin. llama.cpp is linked in
# from ports/llama_cpp, built first, so the package needs nothing else to run.
ocaml_program bin/boffin.exe bin/boffin Command.rdef
ocaml_program bin/boffin_server.exe bin/boffin_server Server.rdef
ocaml_program bin/window.exe apps/Boffin Boffin.rdef Icon.rdef

deskbar_menu Boffin
create_package
