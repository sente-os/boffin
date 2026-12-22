# Changes

## 0.2.3 (2026-12-22)

A model is told plainly what to do, and the package links to its source.

### Changed

- The package names its repository on GitHub as its homepage first, which
  HaikuDepot links to, and getsente.io second.

### Fixed

- What Boffin tells a model first no longer gives it Boffin's name or asks it
  to doubt itself: a small model signed what it wrote for you as Boffin, left
  blanks for you to fill in, and ended right answers with "I'm unsure".

## 0.2.2 (2026-12-21)

About names the version that is installed.

### Fixed

- About shows the version that is installed: it showed the one before.

## 0.2.1 (2026-12-21)

A model is not told the date before each chat.

### Fixed

- A model is no longer told the date before each chat, which it took as said
  by the person and answered: Gemma greeted every chat with it.
- The message box is drawn as the system's own field.
- Text stands in the middle of its buttons and fields, whatever its font.

## 0.2.0 (2026-12-19)

Answers are laid out as pages are, and no chat is lost in silence.

### New

- An answer is laid out as Sente's Markdown lays out a page: lists close
  together, quotes, tables, ticked tasks, and links that open.
- Words selected in an answer are copied with Alt+C, across its paragraphs.

### Fixed

- A chat that could not be kept, as on a full disk, is said not to be.
- Boffin ends with its window: it went on unseen while it downloaded a model or
  asked a question, and could not be opened again till then. What it was
  answering is kept as far as it went.
- A conversation sent by Spotty while Boffin answers another is kept among the
  chats, where it was lost.
- A model removed lets go of its memory and its room on the disk at once, and
  one tuned while it loads is loaded again as tuned.
- A chat deleted while its model loads is not answered, and one that was never
  kept can be deleted.
- The page and the settings no longer ask for a model, or tell of a download
  that failed, once the model is there.
- A question of more than one line is no longer cut in its bubble.
- Chats begun within two minutes of each other stay in order, the newest
  first, when Boffin is opened again.

## 0.1.0 (2026-12-16)

First public release.

### New

- A chat with a language model that runs on this computer, offline: what you
  write never leaves it. Conversations are kept between runs.
- Models are chosen and downloaded in its window, which says when one needs
  more room than the disk has.
- Any program can ask the model, through one service that loads it when asked
  and unloads it after five idle minutes. The messages are in the README.
