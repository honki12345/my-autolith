# Version control

Edit the Emacs client and terminal launcher in `emacs/autolith.el/`. Run `make -C emacs/autolith.el check` with a local World, or `test` offline. For private image changes, inspect the selected replay script and export only reviewed definitions to `core/`. Update the tested version in README.md when appropriate.

Review the staged diff, check for personal data and secrets, and commit related changes together. This repository is public. Publish only with user authorization. Keep local state, credentials, transcripts, binary images and generated manifests outside Git.
