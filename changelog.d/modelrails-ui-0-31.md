### Added

- `ui :quote` lets people quote a text, or the part they select, in a text area or the rich text editor.
- `f.file_field` can show the chosen images (`preview: true`) and take a pasted file (`paste: true`).
- `ui :hover_card` can load its content when it opens (`src:`).

### Changed

- A hover card opens after the mouse has rested on it for 300 ms. The keyboard still opens it at once.

### Fixed

- A part that loads later (`ui :deferred`) no longer says "loading" forever after the server refuses it.
- One Tab leaves an autocomplete with a long list. It took two.
