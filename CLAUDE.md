# dotfiles-backup

Files under `home/` are installed to the same path under `~` by `install.sh`. Edit them here, not in `~`. This repo is public: no secrets or employer-internal details.

## Installing on a machine
1. Run `./install.sh --check` and show the user anything that exists only in their `~` copy. Ask whether to port it into the repo before it's replaced.
2. Ask whether to symlink (the default) or `--copy` (e.g. on a work machine). Installing `.tmux.conf` can change running tmux sessions immediately, so say so.
3. Run `./install.sh` with a long timeout or in the background: building YouCompleteMe takes a while.
4. The script ends with steps only the user can do (passwords, macOS permissions). Pass those on, wait, then re-run it to finish and confirm.
