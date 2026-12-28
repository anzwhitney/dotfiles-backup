# dotfiles-backup

## Setup
- The Claude Code config (CLAUDE.md, the status line script and the `block-rm-rf.py` hook) lives in [awhitney-personal-agent-skills](https://github.com/sqsp-scratchpad/awhitney-personal-agent-skills) under `claude/`, and that repo's `install.sh` symlinks it into `~/.claude`.
- Everything else is copied by hand. tmux is applied by hand on purpose: the tmux-autoreload plugin re-sources `~/.tmux.conf` into running sessions as soon as it changes, so copy `.tmux.conf` over only when ready for that.
- concatenate .bashrc onto existing .bashrc, if there's already locally-relevant stuff there
- On macOS, bash login shells (including tmux panes) read `~/.bash_profile` and skip `~/.profile`, so put `source ~/.bashrc` in `~/.bash_profile`. `.profile` is only for software that sources it manually under `/bin/sh`; if that happens, protect the `.bashrc` sourcing with a check that we're actually using bash.
- separate setup required for [The Fuck](https://github.com/nvbn/thefuck)
- may need to set up [Vundle](https://github.com/VundleVim/Vundle.vim)
- must run `:PluginInstall` in vim for plugins to take effect
- must clone tmux plugin manager (so it can then install all the other plugins):
```
git clone git@github.com:tmux-plugins/tpm.git ~/.tmux/plugins/tpm
```
- for git completion, must download script as follows:
```
curl https://raw.githubusercontent.com/git/git/master/contrib/completion/git-completion.bash -o ~/.git-completion.bash
```

## Split View navigation (macOS, optional)
`C-h`/`C-l` move through vim splits, tmux panes and fullscreen Split View windows (e.g. a browser next to the terminal) as if they were one row. [Hammerspoon](https://www.hammerspoon.org) switches the windows; tmux and vim call it through `.local/bin/focus-window-at-edge` when they're at their left/right edge. Without Hammerspoon or the script, `C-h`/`C-l` just move between vim splits and tmux panes as usual.

Requires Homebrew in `/opt/homebrew` (otherwise edit `PATH` in `focus-window-at-edge`), and vim-tmux-navigator installed in both vim (`:PluginInstall`) and tmux (tpm, then `prefix + I`).

1. Install Hammerspoon, which also installs the `hs` command:
   ```
   brew install --cask hammerspoon
   ```
2. From the root of this repo, copy the config and script (if you already have a `~/.hammerspoon/init.lua`, merge them instead):
   ```
   mkdir -p ~/.hammerspoon ~/.local/bin
   cp .hammerspoon/init.lua ~/.hammerspoon/
   cp .local/bin/focus-window-at-edge ~/.local/bin/
   chmod +x ~/.local/bin/focus-window-at-edge
   ```
3. If the terminal isn't Terminal.app, set `TERMINAL` at the top of `~/.hammerspoon/init.lua` to its bundle ID, which you can look up with e.g. `osascript -e 'id of app "iTerm"'`.
4. Open Hammerspoon (`open -a Hammerspoon`).
   - **You, by hand** (macOS doesn't let a script or agent do this): enable Hammerspoon in System Settings > Privacy & Security > Accessibility.
   - Then quit and reopen Hammerspoon; it may not notice the permission until restarted.
5. Check the permission (should print `true`) and turn on launch at login:
   ```
   hs -q -c 'hs.accessibilityState()'
   hs -q -c 'hs.autoLaunch(true)'
   ```
6. Copy over `.tmux.conf` and `.vimrc`, run `tmux source-file ~/.tmux.conf`, and restart any open vim sessions.
7. Put the terminal and another app side by side in fullscreen Split View (hover over the green button and pick a full screen left/right option), then try `C-h`/`C-l`.

Good to know:
- Only fullscreen windows are switched, so on a normal desktop `C-h` still works as backspace in other apps. In Split View it doesn't in the right-hand app.
- A zoomed tmux pane counts as being at both edges.
- Keys pressed in vim's terminal and netrw buffers use the plugin's own mappings, so they don't switch windows.
