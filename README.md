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
- **For every app**: the Boffin Kit's service answers any app from one model, by [its messages](client/README.md).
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

## Contributing

See [AGENTS.md](AGENTS.md).

## Credits

Models are run by [llama.cpp](https://github.com/ggml-org/llama.cpp), © the ggml
authors, under the MIT licence.

## Licence

MIT, copyright Sente. See [LICENSE](LICENSE).
