#!/bin/bash
NAME=boffin VERSION=0.2.2 REVISION=1
SUMMARY="A local AI assistant"
DESCRIPTION="Chat with a language model that runs on your own computer, \
offline. Other apps can use it too, through a shared system service."
LICENSE="MIT" COPYRIGHT="2026 Sente"
HOMEPAGE="https://github.com/sente-os/boffin https://getsente.io"
. "$(dirname "$0")/../lib.sh"

# Run from sente-os/packages, which has lib.sh: this folder is its
# packages/boffin, and this repository its src/boffin. llama.cpp is linked in
# from ports/llama_cpp, built first, so the package needs nothing else to run.
ocaml_program bin/boffin.exe bin/boffin Command.rdef
ocaml_program bin/boffin_server.exe bin/boffin_server Server.rdef
ocaml_program bin/window.exe apps/Boffin Boffin.rdef Icon.rdef

deskbar_menu Boffin
create_package
