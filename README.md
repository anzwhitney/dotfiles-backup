# dotfiles-backup

## Installing
For macOS with [Homebrew](https://brew.sh) (install that first):

```
git clone git@github.com:anzwhitney/dotfiles-backup.git ~/dotfiles-backup
cd ~/dotfiles-backup
./install.sh --check   # show how this machine's files differ; changes nothing
./install.sh
```

Or ask Claude Code to do it from this directory; `CLAUDE.md` tells it how.

This symlinks everything in `home/` into `~`, and installs the tools in the `Brewfile`, git completion, the vim and tmux plugins, and YouCompleteMe. Use `--copy` where local edits shouldn't end up in this repo (e.g. a work machine), and `--no-ycm` to skip the slow YouCompleteMe build. Files it replaces are backed up to `~/.dotfiles-backup-<timestamp>/`.

**Some steps need a person**, because macOS won't let a script or agent do them: granting Hammerspoon Accessibility access and changing the login shell. The script lists whichever are still needed at the end; do those and run it again.

## Notes
- `.tmux.conf` is always copied, never symlinked: the tmux-autoreload plugin applies changes to `~/.tmux.conf` to running sessions immediately, so re-run `install.sh` only when ready for that.
- With symlinks, a `git pull` or branch switch in this checkout changes the live files.
- On macOS, bash login shells (including tmux panes) read `~/.bash_profile` if it exists and skip `~/.profile`, so it needs to `source ~/.bashrc`. `.profile` is otherwise only for software that sources it manually under `/bin/sh`; if that happens, protect the `.bashrc` sourcing with a check that we're actually using bash.
- The Claude Code config (CLAUDE.md, the status line script and the `block-rm-rf.py` hook) lives in [awhitney-personal-agent-skills](https://github.com/sqsp-scratchpad/awhitney-personal-agent-skills) under `claude/`, and that repo's `install.sh` symlinks it into `~/.claude`.
- `local-dotfiles/` is machine-specific reference material and isn't installed.

## Split View navigation
`C-h`/`C-l` move through vim splits, tmux panes and fullscreen Split View windows (e.g. a browser next to the terminal) as if they were one row. [Hammerspoon](https://www.hammerspoon.org) switches the windows; tmux and vim call it through `~/.local/bin/focus-window-at-edge` when they're at their left/right edge. Without Hammerspoon, `C-h`/`C-l` just move between vim splits and tmux panes as usual.

To try it, put the terminal and another app side by side in fullscreen Split View (hover over the green button and pick a full screen left/right option).

- If the terminal isn't Terminal.app, set `TERMINAL` at the top of `home/.hammerspoon/init.lua` to its bundle ID, which you can look up with e.g. `osascript -e 'id of app "iTerm"'`.
- Only fullscreen windows are switched, so on a normal desktop `C-h` still works as backspace in other apps. In Split View it doesn't in the right-hand app.
- A zoomed tmux pane counts as being at both edges.
- Keys pressed in vim's terminal and netrw buffers use the plugin's own mappings, so they don't switch windows.
