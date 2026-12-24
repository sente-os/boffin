# Boffin

**A local AI assistant for [Haiku](https://www.haiku-os.org).**

Boffin lets you chat with Gemma, Llama, Qwen and other AI models on your own
computer. Ask a question, translate text or get help with your writing, in
private and without a subscription.

[![ci](https://img.shields.io/github/actions/workflow/status/sente-os/boffin/ci.yml?branch=main&label=ci)](https://github.com/sente-os/boffin/actions/workflows/ci.yml)
[![release](https://img.shields.io/github/v/release/sente-os/boffin?label=release)](https://github.com/sente-os/boffin/releases)
[![licence](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)
![For Haiku](https://img.shields.io/badge/for-Haiku-f2cb5c)

<p align="center"><img src="https://raw.githubusercontent.com/sente-os/packages/main/registry/boffin/screenshot-1.png" width="820" alt="A chat in Boffin: what to see in Greenwich, how to get there, and a question put into French"></p>

## Features

- **No internet needed**: download a model, and from then on nothing you write is sent anywhere.
- **Works with [Spotty](https://github.com/sente-os/spotty) out of the box**: press Alt+Space, ask, and read the answer right there.
- **Your choice of model**: a small one answers sooner, a bigger one better.
- **Answers the way you like them**: write your instructions once, and they hold in every chat.

Models small enough for a home computer make mistakes, so check what matters.

<p align="center"><img src="https://raw.githubusercontent.com/sente-os/packages/main/registry/boffin/screenshot-2.png" width="820" alt="The models Boffin offers: one on this computer, the others to download"></p>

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

## Contributing

See [AGENTS.md](AGENTS.md). To put questions to Boffin's model from an app of your
own, see [its messages](client/README.md).

## Credits

Models are run by [llama.cpp](https://github.com/ggml-org/llama.cpp), © the ggml
authors, under the MIT licence.

## Licence

MIT, copyright Sente. See [LICENSE](LICENSE).
