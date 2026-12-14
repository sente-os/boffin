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
chats/    conversations kept between runs, one flattened message each,
          in ~/config/settings/Brain/Chats
models/   the models offered, each a GGUF file on Hugging Face with its
          SHA-256, and those in ~/config/non-packaged/data/Brain/models
engine/   a model loaded and answering: llama_stubs.c over libllama, on
          Haiku; elsewhere/ a stand-in that loads nothing
service/  the service's requests and answers, as messages between
          programs; their queue, the one model loaded for the first and
          unloaded once idle; the answer without the model's thinking
bin/      brain_server, the service, a background program others send
          their questions to; brain, the command, which asks it;
          window.mlx, Brain, the window that chats with a model, on guitype
test/     tests
package/  its package's build; sente-os/packages builds it on Haiku
  ports/llama_cpp/  llama.cpp's static libraries, built first, which the
                    program is linked with
```

## Rules

- A model runs on this computer, or not at all: nothing sends a person's
  text elsewhere. Downloading a model is the only time Brain goes online.
- A model downloaded is kept only if its SHA-256 is the catalogue's: a new
  one in `models/models.ml` comes with its size and hash, read from Hugging
  Face's API.
- The package holds all it needs: llama.cpp is linked in, and it requires
  nothing but the system.
- libllama is called from one place, `engine/llama_stubs.c`; what takes
  long there lets go of the OCaml runtime.
- Programs reach the model through the service alone, by messages to
  `application/x-vnd.sente-brain-server`; only Brain's window runs the
  engine itself, until it too asks the service.
