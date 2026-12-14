OPAM := opam exec --switch=brain --

.PHONY: setup build test lint

setup:
	@opam switch list --short | grep -qx brain || opam switch create brain --empty -y
	opam repo add open-opam https://github.com/open-opam/opam-repository.git --switch=brain --rank=1
	opam install . --switch=brain --deps-only --with-test --with-dev-setup -y

build:
	$(OPAM) dune build @all

test:
	$(OPAM) dune test --force

lint:
	$(OPAM) dune build @all
	$(OPAM) dune build --profile release @all
	$(OPAM) dune build @fmt
	$(OPAM) litany check
