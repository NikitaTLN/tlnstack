#!/usr/bin/env bash
# Set up a fresh machine from this repo. Idempotent: run it again to update.
#
# It clones the third-party skill sources, installs the two sync scripts into
# ~/.local/bin, then installs this repo's instructions and skills and the
# third-party tstack and unslop skills.
#
# It does not install the tools themselves or the hub bearer token. See
# docs/new-machine.md.
set -euo pipefail

self=$(readlink -f "${BASH_SOURCE[0]}")
REPO="${TLNSTACK_REPO:-$(cd "$(dirname "$self")/.." && pwd)}"
BIN_DIR="${TLNSTACK_BIN:-$HOME/.local/bin}"

TSTACK_REPO="${TSTACK_REPO:-$HOME/.local/share/tstack}"
UNSLOP_REPO="${UNSLOP_REPO:-$HOME/.local/share/unslop}"
MATT_REPO="${MATT_REPO:-$HOME/.local/share/mattpocock-skills}"
TSTACK_SYNC_DIR="${TSTACK_SYNC_DIR:-$HOME/.local/share/tstack-sync}"

WINDOWS=0
case "$(uname -s 2>/dev/null || echo unknown)" in
  MINGW*|MSYS*|CYGWIN*) WINDOWS=1 ;;
esac

log() { printf '\n== %s ==\n' "$1"; }

clone_or_pull() {
  local url="$1" dir="$2" lf=()
  # Git for Windows would check the skills out with CRLF.
  if [ "$WINDOWS" = 1 ]; then lf=(-c core.autocrlf=input); fi
  if [ -d "$dir/.git" ]; then
    git -C "$dir" pull --quiet --ff-only
    echo "updated $dir"
  else
    mkdir -p "$(dirname "$dir")"
    git clone --quiet ${lf[@]+"${lf[@]}"} "$url" "$dir"
    echo "cloned  $dir"
  fi
}

# Put a script on PATH. Linux and macOS get a symlink. In Git Bash `ln -s` makes
# a copy, which goes stale and can't find its repo, so Windows gets a launcher
# for bash plus a .cmd for PowerShell and cmd, where `bash` is WSL.
install_command() {
  local src="$1" name="$2"
  if [ "$WINDOWS" = 1 ]; then
    rm -f "$BIN_DIR/$name"
    printf '#!/bin/sh\nexec "%s" "$@"\n' "$src" > "$BIN_DIR/$name"
    chmod +x "$BIN_DIR/$name"
    printf '@"%s" -l "%s" %%*\r\n' "$(cygpath -w "$(git_bash)")" "$(cygpath -w "$BIN_DIR/$name")" \
      > "$BIN_DIR/$name.cmd"
    echo "wrote   $BIN_DIR/$name (and $name.cmd)"
  else
    ln -sf "$src" "$BIN_DIR/$name"
    echo "linked  $BIN_DIR/$name"
  fi
}

# bin/bash.exe sets up the Git Bash environment; usr/bin/bash.exe alone does not.
# A scoop git has a stable `current` path that survives updates.
git_bash() {
  local scoop="$HOME/scoop/apps/git/current/bin/bash.exe"
  if [ -x "$scoop" ]; then echo "$scoop"; else echo "$(cygpath -m / | sed 's#/$##')/bin/bash.exe"; fi
}

log "git identity"
if [ -z "$(git config --global user.email || true)" ]; then
  git config --global user.name "${GIT_NAME:-Nikita Ljubimov}"
  git config --global user.email "${GIT_EMAIL:-nikitaljubimov@gmail.com}"
  echo "set global git identity"
else
  echo "global git identity already set: $(git config --global user.name) <$(git config --global user.email)>"
fi

log "third-party skill sources"
clone_or_pull https://github.com/t3dotgg/tstack "$TSTACK_REPO"
clone_or_pull https://github.com/heydamir/unslop "$UNSLOP_REPO"
clone_or_pull https://github.com/mattpocock/skills "$MATT_REPO"

log "install the sync scripts"
mkdir -p "$TSTACK_SYNC_DIR" "$BIN_DIR"
install -m 0755 "$REPO/scripts/tstack-sync.sh" "$TSTACK_SYNC_DIR/sync.sh"
install_command "$TSTACK_SYNC_DIR/sync.sh" tstack-sync
for name in tlnstack restore-projects codex-hub-catalog; do
  install_command "$REPO/scripts/$name" "$name"
done

# Windows has no python3: the name is a Microsoft Store stub. The skills and
# project setups call python3, so forward it to the real Python.
if [ "$WINDOWS" = 1 ] && [ ! -e "$BIN_DIR/python3" ]; then
  printf '#!/bin/sh\nexec python "$@"\n' > "$BIN_DIR/python3"
  chmod +x "$BIN_DIR/python3"
  printf '@python %%*\r\n' > "$BIN_DIR/python3.cmd"
  echo "wrote   $BIN_DIR/python3 (and python3.cmd)"
fi

log "install this repo's instructions and skills"
"$REPO/scripts/tlnstack"

log "install the third-party tstack and unslop skills"
TSTACK_REPO="$TSTACK_REPO" UNSLOP_REPO="$UNSLOP_REPO" "$TSTACK_SYNC_DIR/sync.sh"

log "done"
cat <<EOF
Next:
  1. Make sure $BIN_DIR is on PATH.
  2. Sign in natively: claude, codex login, and the desktop apps.
     (The CLI proxy hub is paused; don't set it up.)
  3. Verify: tlnstack --check && tstack-sync --check
  4. Projects: restore-projects --setup --worktrees  (docs/projects.md)
EOF
