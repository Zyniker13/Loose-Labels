# Claude in This Repository

- Call the user **Mahler**. Change this repository by pull request, never by a push to `main`.
- Read `README.md` and `docs/DESIGN.md` first. This repository is public: keep anything about other projects or how the work is organized out of it.
- Every device must build the same puzzle from the same seed. Anything that changes a puzzle (the generator, the wording of a slip, ColorBook, or the seeds) makes old telegram codes wrong, so it must raise `TelegramCode.edition`. `dayOneNeverChanges` guards this.
- `Packages/ColorBook` is an unchanged copy of a shared package; `Packages/ColorBook/Tools/checksums.sh` checks it.
- No text typed by one player ever reaches another. Telegrams are codes.
- Add a test with every change in behavior. Never commit secrets, signing files, or `.env` contents.
