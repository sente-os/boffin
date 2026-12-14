# AGENTS.md

The Brain Kit is in OCaml and C: a language model on the computer itself,
for Haiku and air/OS, run by llama.cpp, for any program to use.

## Commands

```sh
make setup    # once
make test
make lint
```

They run on any system; the tests that need a model run where llama.cpp
is built, Haiku, with `BRAIN_TEST_MODEL` naming a GGUF file.

## Layout

```
engine/   a model loaded and answering: llama_stubs.c over libllama, on
          Haiku; elsewhere/ a stand-in that loads nothing
bin/      brain, the command
test/     tests
package/  its package's build; sente-os/packages builds it on Haiku
  ports/llama_cpp/  llama.cpp's static libraries, built first, which the
                    program is linked with
```

## Rules

- A model runs on this computer, or not at all: nothing sends a person's
  text elsewhere.
- The package holds all it needs: llama.cpp is linked in, and it requires
  nothing but the system.
- libllama is called from one place, `engine/llama_stubs.c`; what takes
  long there lets go of the OCaml runtime.
