### Changed

- Rails moves to a main commit from 2026-12-31. If your app draws its own attachments in the rich text editor and that partial lists its locals, add `in_editor: true` to the list, or the form raises an error.
- A document with several files reads their details from the database together, not one file at a time.
