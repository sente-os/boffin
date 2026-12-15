#!/bin/bash
NAME=boffin VERSION=0.1.0 REVISION=54
SUMMARY="The Boffin Kit, a language model on this computer"
DESCRIPTION="Runs a language model on this computer's processor, offline, \
for Sente's programs. Boffin, its window, chats with a model; the command \
boffin asks its service, which answers every program."
LICENSE="MIT" COPYRIGHT="2026 Sente"
HOMEPAGE="https://getsente.io"
. "$(dirname "$0")/../lib.sh"

# Run on Haiku from sente-os/packages, which has lib.sh: this folder is its
# packages/boffin, and this repository its src/boffin. llama.cpp is linked in
# from ports/llama_cpp, built and installed first, so the package needs
# nothing else to run.
ocaml_libraries
opam exec -- dune build --profile release bin/boffin.exe bin/window.exe \
	bin/boffin_server.exe > "$WORK/build.log" 2>&1
mkdir -p "$STAGE$PREFIX/bin"
for program in boffin:Command boffin_server:Server; do
	name=${program%%:*}
	cp "_build/default/bin/$name.exe" "$STAGE$PREFIX/bin/$name"
	chmod 755 "$STAGE$PREFIX/bin/$name"
	rc -o "$WORK/$name.rsrc" "$REPO/packages/boffin/${program#*:}.rdef"
	xres -o "$STAGE$PREFIX/bin/$name" "$WORK/$name.rsrc"
	mimeset -f "$STAGE$PREFIX/bin/$name"
done

APP=$STAGE$PREFIX/apps/Boffin
mkdir -p "$(dirname "$APP")"
cp _build/default/bin/window.exe "$APP"
chmod 755 "$APP"
rc -o "$WORK/Boffin.rsrc" "$REPO/packages/boffin/Boffin.rdef" \
	"$REPO/packages/boffin/Icon.rdef"
xres -o "$APP" "$WORK/Boffin.rsrc"
mimeset -f "$APP"

# In Deskbar's menu, where a program is looked for.
MENU=$STAGE$PREFIX/data/deskbar/menu/Applications
mkdir -p "$MENU"
ln -s ../../../../apps/Boffin "$MENU/Boffin"

create_package lib:libcurl
