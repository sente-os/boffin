# AGENTS.md

The Boffin Kit is in OCaml and C: a language model on the computer itself,
for Haiku, run by llama.cpp, for any program to use.

## Commands

```sh
make setup    # once
make test
make lint
```

They run on any system; the tests that need a model run where llama.cpp
is built, Haiku, with `BOFFIN_TEST_MODEL` naming a GGUF file.

## Layout

```
chats/    conversations kept between runs, one flattened message each,
          in ~/config/settings/Boffin/Chats
models/   the models offered, each a GGUF file on Hugging Face with its
          SHA-256, and those in ~/config/non-packaged/data/Boffin/models
engine/   a model loaded and answering: llama_stubs.c over libllama, on
          Haiku; elsewhere/ a stand-in that loads nothing
prose/    an answer's Markdown and maths read and laid out, as Sente's
          Markdown does a document's page
client/   boffin-client, which sends the service's messages, written in
          its README.md, for a program built with the Boffin Kit: a session,
          streamed and cancelled; and the messages themselves, which
          guitype's Program carries; it never links llama.cpp
service/  the service's queue, the one model loaded for the first and
          unloaded once idle; the answer without the model's thinking
screens/  Boffin's window, which chats with a model, on guitype: given the
          engine, the chats' folder, downloads, links and the clipboard by
          bin/, so that a test opens it on others
bin/      boffin_server, the service, a background program others send
          their questions to; boffin, the command, which asks it;
          window, Boffin, which opens the window on this computer
test/     tests; test_screens uses the window as a person would, with no
          display
package/  its package's build; sente-os/packages builds it on Linux
  ports/llama_cpp/  llama.cpp's static libraries, built first, which the
                    program is linked with
```

## Rules

- A model runs on this computer, or not at all: nothing sends a person's
  text elsewhere. Downloading a model is the only time Boffin goes online.
- A model downloaded is kept only if its SHA-256 is the catalogue's: a new
  one in `models/models.ml` comes with its size and hash, read from Hugging
  Face's API.
- The package holds all it needs: llama.cpp is linked in, and it requires
  nothing but the system.
- libllama is called from one place, `engine/llama_stubs.c`; what takes
  long there lets go of the OCaml runtime.
- Programs reach the model through the service alone, by `boffin-client`;
  only Boffin's window runs the engine itself, until it too asks the
  service. The client is the Boffin Kit's, not guitype's: guitype carries
  any program's messages and knows nothing of the model.
