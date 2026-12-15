# The Boffin Kit

A language model on this computer, offline, for any program on Haiku and
air/OS to use. Its service, `boffin_server`, answers every program from
one model, which it loads when asked and unloads after five idle minutes.
Uninstalled, it quits.
Boffin, its window, chats with the model.

## Asking it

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
