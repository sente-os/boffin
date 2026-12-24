# Changes

## 0.2.4 (2026-12-24)

The list of chats can be dragged, and holds the button for a new chat.

### Changed

- The list of chats can be made wider or narrower by the dotted line beside
  it. Made too narrow for names, it folds to its icons, with a button on top
  to open it again.
- New chat is a button at the foot of the list of chats, no longer a pencil
  beside the model.
- The signs on Send, Stop, Download and Remove are Fluent's, as in Sente's
  other apps.
- Its description in Bento and HaikuDepot is the one on its page at
  getsente.io.

### Fixed

- Boffin can be quit while one of its menus is open. It could crash.

## 0.2.3 (2026-12-22)

A model no longer signs what it writes for you as Boffin.

### Changed

- Boffin's link in HaikuDepot opens its page on GitHub, where its source is.

### Fixed

- What Boffin tells a model first no longer gives it Boffin's name or asks it
  to doubt itself: a small model signed what it wrote for you as Boffin, left
  blanks for you to fill in, and ended right answers with "I'm unsure".

## 0.2.2 (2026-12-21)

About shows the version you have installed.

### Fixed

- About shows the version that is installed: it showed the one before.

## 0.2.1 (2026-12-21)

A model no longer greets you with the date.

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
