#!/bin/bash
NAME=boffin VERSION=0.2.4 REVISION=1
SUMMARY="A local AI assistant"
DESCRIPTION="Boffin lets you chat with Gemma, Llama, Qwen and other AI models \
on your own computer. Ask a question, translate text or get help with your \
writing, in private and without a subscription."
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
