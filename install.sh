#!/usr/bin/env bash
# Set up this repo's dotfiles and the tools they rely on (macOS + Homebrew).
#
# Usage: ./install.sh [--check] [--copy] [--no-ycm]
#   --check   only show how the files in $HOME differ from home/; change nothing
#   --copy    copy files instead of symlinking them, e.g. on a work machine where
#             local edits shouldn't end up in this repo
#   --no-ycm  skip building YouCompleteMe (the slow part)
#
# Safe to re-run: finished steps are skipped, and any file that would be replaced
# is backed up first. Never asks for a password; steps that need a person are
# listed at the end. Do those, then run it again.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
CHECK=0 MODE=link YCM=1
for arg in "$@"; do
  case "$arg" in
    --check) CHECK=1 ;;
    --copy) MODE=copy ;;
    --no-ycm) YCM=0 ;;
    *) echo "unknown option: $arg (see the top of install.sh)" >&2; exit 2 ;;
  esac
done

TODO="" FAILED=0
todo() { TODO="$TODO
- $*"; }
warn() { echo "warn:    $*" >&2; FAILED=1; }

# --- Files --------------------------------------------------------------------
# .tmux.conf is always copied: tmux-autoreload applies any change to it at once,
# so a symlink would let a git pull or checkout reconfigure running sessions.
mode_for() { if [ "$1" = .tmux.conf ]; then echo copy; else echo "$MODE"; fi; }

is_placed() { # FILE MODE
  if [ "$2" = link ]; then
    [ "$(readlink "$HOME/$1")" = "$REPO/home/$1" ]
  else
    [ ! -L "$HOME/$1" ] && cmp -s "$REPO/home/$1" "$HOME/$1"
  fi
}

place() { # FILE
  local src="$REPO/home/$1" dest="$HOME/$1" mode
  mode="$(mode_for "$1")"
  if is_placed "$1" "$mode"; then echo "ok:      ~/$1"; return; fi
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    mkdir -p "$(dirname "$BACKUP/$1")"
    mv "$dest" "$BACKUP/$1"
    echo "backup:  $BACKUP/$1"
  fi
  mkdir -p "$(dirname "$dest")"
  if [ "$mode" = link ]; then ln -s "$src" "$dest"; else cp -p "$src" "$dest"; fi
  echo "$mode:    ~/$1"
}

FILES="$(cd "$REPO/home" && find . -type f ! -name .DS_Store | sed 's|^\./||' | sort)"

if [ "$CHECK" = 1 ]; then
  while read -r f; do
    if [ ! -e "$HOME/$f" ]; then echo "missing: ~/$f"
    elif cmp -s "$REPO/home/$f" "$HOME/$f"; then echo "same:    ~/$f"
    else echo "differs: ~/$f (-: only in ~, +: only in repo)"; diff -u "$HOME/$f" "$REPO/home/$f" || true
    fi
  done <<< "$FILES"
  exit 0
fi

if [ "$(uname -s)" != Darwin ]; then echo "only macOS is supported" >&2; exit 1; fi
if [ "$MODE" = link ] && [ -f "$REPO/.git" ]; then
  echo "this is a temporary git worktree, so links to it would break; run from the main checkout or use --copy" >&2
  exit 1
fi
if ! command -v brew >/dev/null && [ ! -x /opt/homebrew/bin/brew ]; then
  echo "install Homebrew first (needs your password): https://brew.sh" >&2
  exit 1
fi
eval "$("$(command -v brew || echo /opt/homebrew/bin/brew)" shellenv)"

# --- Tools and plugins (before the config that uses them) -----------------------
brew bundle install --no-upgrade --file="$REPO/Brewfile" || warn "brew bundle failed"

if [ ! -f ~/.git-completion.bash ]; then
  curl -fsSL -o ~/.git-completion.bash \
    https://raw.githubusercontent.com/git/git/master/contrib/completion/git-completion.bash \
    || warn "couldn't download git-completion.bash"
fi

# Clone plugins directly rather than through Vundle and tpm, which need a working
# vim and a running tmux. Both still manage them afterwards.
clone_plugins() { # DIR; reads owner/name lines
  local repo dest
  while read -r repo; do
    dest="$1/$(basename "$repo")"
    if [ -d "$dest" ]; then echo "ok:      $dest"; continue; fi
    echo "clone:   $dest"
    if ! git clone -q --depth 1 --recurse-submodules --shallow-submodules \
        "https://github.com/$repo" "$dest" < /dev/null; then
      rm -rf "$dest" # a partial clone would look finished next time
      warn "couldn't clone $repo"
    fi
  done
}
sed -nE "s/^Plugin '([^']+)'.*/\1/p" "$REPO/home/.vimrc" | clone_plugins ~/.vim/bundle || FAILED=1
sed -nE "s/^set -g @plugin '([^']+)'.*/\1/p" "$REPO/home/.tmux.conf" | clone_plugins ~/.tmux/plugins || FAILED=1

while read -r f; do place "$f"; done <<< "$FILES"

# --- YouCompleteMe --------------------------------------------------------------
# Python always works; C-family is added here, and other languages if their
# toolchain is installed. Each is installed separately, so one failure (e.g. an
# outdated Go) doesn't block the rest, and a marker file records each success so
# that re-runs only do what's missing.
ycm=~/.vim/bundle/YouCompleteMe
if [ "$YCM" = 1 ] && [ -d "$ycm" ]; then
  # Name the Brewfile's python: YouCompleteMe needs 3.12+, and python3 may be older
  ycm_step() { # NAME [INSTALL_FLAG...]
    local marker="$ycm/.installed-$1"
    if [ -e "$marker" ]; then echo "ok:      YouCompleteMe $1"; return; fi
    shift
    if (cd "$ycm" && "$(brew --prefix python)/bin/python3" install.py "$@"); then
      touch "$marker"
    else
      warn "YouCompleteMe: install.py $* failed"
      return 1
    fi
  }
  if ycm_step core; then
    ycm_step clangd --skip-build --clangd-completer || true
    if command -v go >/dev/null; then ycm_step go --skip-build --go-completer || true; fi
    if command -v npm >/dev/null; then ycm_step ts --skip-build --ts-completer || true; fi
    if java -version >/dev/null 2>&1; then ycm_step java --skip-build --java-completer || true; fi
  fi
fi

# --- Hammerspoon ----------------------------------------------------------------
# perl's alarm is a timeout: hs can hang while Hammerspoon is starting or blocked.
hs_eval() { perl -e 'alarm 5; exec @ARGV' hs -q -c "$1" < /dev/null 2>/dev/null || true; }
if [ -d /Applications/Hammerspoon.app ]; then
  if [ "$(hs_eval 'hs.accessibilityState()')" != true ]; then
    # It may not notice a new config or permission until it restarts
    killall Hammerspoon 2>/dev/null || true
    sleep 1
    open -g -a Hammerspoon || true
    sleep 4
  fi
  if [ "$(hs_eval 'hs.accessibilityState()')" = true ]; then
    hs_eval 'hs.autoLaunch(true)' >/dev/null
    hs_eval 'hs.reload()' >/dev/null
    echo "ok:      Hammerspoon"
  else
    todo "Enable Hammerspoon in System Settings > Privacy & Security > Accessibility"
  fi
fi

# --- What's left for a person -----------------------------------------------------
bash_path="$(brew --prefix)/bin/bash"
if [ "$(dscl . -read ~ UserShell | awk '{print $2}')" != "$bash_path" ]; then
  if ! grep -qxF "$bash_path" /etc/shells; then
    todo "Allow Homebrew's bash as a login shell: echo $bash_path | sudo tee -a /etc/shells"
  fi
  todo "Make it your login shell: chsh -s $bash_path"
fi
if [ -f ~/.bash_profile ] && ! grep -q bashrc ~/.bash_profile; then
  todo "Add 'source ~/.bashrc' to ~/.bash_profile (login shells read that instead of ~/.profile)"
fi

if [ -d "$BACKUP" ]; then
  echo; echo "Replaced files are in $BACKUP; copy over anything you still need."
fi
echo; echo "Open a new shell, restart vim, and run 'tmux source-file ~/.tmux.conf' to pick up changes."
if [ -n "$TODO" ]; then
  echo; echo "Only you can do these (password or system permission). Then run install.sh again:$TODO"
fi
if [ "$FAILED" = 1 ]; then echo; echo "Some steps failed; see the warnings above." >&2; exit 1; fi
