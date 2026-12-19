# Boffin

**A local AI assistant for [Haiku](https://www.haiku-os.org).**

Boffin runs language models on your own computer. Once a model is downloaded,
it works offline: nothing you write is sent anywhere, and your conversations
are kept on your computer. Other apps can use the same model, through a shared
system service.

[![ci](https://img.shields.io/github/actions/workflow/status/sente-os/boffin/ci.yml?branch=main&label=ci)](https://github.com/sente-os/boffin/actions/workflows/ci.yml)
[![release](https://img.shields.io/github/v/release/sente-os/boffin?label=release)](https://github.com/sente-os/boffin/releases)
[![licence](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)
![For Haiku](https://img.shields.io/badge/for-Haiku-f2cb5c)

## Features

- **A chat window**: Boffin, whose conversations are kept between runs.
- **Private**: going online is for downloading a model alone.
- **For every app**: the Boffin Kit's service answers any app from one model.
- **Out of the way**: the service loads the model when asked, and unloads it after five idle minutes.

## Install

On Haiku, 64-bit Intel or AMD:

```sh
pkgman add-repo https://pkg.getsente.io/haiku/x86_64
pkgman install boffin
```

On [air/OS](https://airos.works), 64-bit ARM:

```sh
pkgman add-repo https://pkg.getsente.io/airos/arm64
pkgman install boffin
```

## For programs

A program asks by messages to the service's signature,
`application/x-vnd.sente-boffin-server`, as it would ask any of Haiku's
servers; the first message starts the service. Nothing is linked: a
program offers what the model does only where the Boffin Kit is installed
and ready, as Games offers an emulator only where its package is.

| Code | Sent by | Fields | What it says |
|---|---|---|---|
| `BKrq` | a program | `id` | Can you answer? |
| `BKrd` | the service | `id`, `ready` (bool) | Whether it has a model to answer with. |
| `BKas` | a program | `id`, `message` (each a message of `role`, `system`, `user` or `assistant`, and `text`) | Answer this conversation. |
| `BKtx` | the service | `id`, `text` | The answer's next part, whole characters. |
| `BKdn` | the service | `id` | The answer is whole, or was stopped. |
| `BKfl` | the service | `id`, `why` | No answer, and why, in a sentence. |
| `BKst` | a program | `id` | Stop that answer. |

Boffin's window, `application/x-vnd.sente-boffin`, takes one message,
which starts it if it is not running:

| Code | Fields | What it says |
|---|---|---|
| `BKcn` | `message`, as in `BKas` | Carry on this conversation, as a new chat. |

`id` is the program's own name for its request; the service answers to
the program that sent it, which a program on guitype hears with
`Program.on_message ~from:"application/x-vnd.sente-boffin-server"`. An
answer is the model's alone, never its thinking. A program that quits
while its answer is written stops it.

A program built with the Boffin Kit can take its client, the opam package
`boffin-client`, which sends these for it: a session, streamed, stopped
when its fiber is cancelled.

## Contributing

See [AGENTS.md](AGENTS.md).

## Credits

Models are run by [llama.cpp](https://github.com/ggml-org/llama.cpp), © the ggml
authors, under the MIT licence.

## Licence

MIT, copyright Sente. See [LICENSE](LICENSE).
