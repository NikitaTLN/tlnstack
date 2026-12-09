#!/usr/bin/env bash
# Sync third-party skills into Claude Code and Codex skill folders.
#
# Usage: tstack-sync.sh [--check]
#   --check  show what would change, write nothing to the skill folders
#
# Sources (name, upstream, clone). Every dir under a source's skills/ is
# installed. Two sources shipping the same skill name is an error.
#
# A skill is only overwritten when its installed copy still matches what the
# last sync installed. Local edits are reported and left alone.
set -euo pipefail

SOURCES=(
  "tstack|https://github.com/t3dotgg/tstack|${TSTACK_REPO:-$HOME/.local/share/tstack}"
  "unslop|https://github.com/heydamir/unslop|${UNSLOP_REPO:-$HOME/.local/share/unslop}"
)
STATE="${TSTACK_STATE:-$HOME/.local/state/tstack-sync}"
TARGETS=(
  "${CLAUDE_SKILLS_DIR:-$HOME/.claude/skills}"
  "${CLAUDE_HUB_SKILLS_DIR:-$HOME/.claude-hub/skills}"
  "${CODEX_SKILLS_DIR:-$HOME/.codex/skills}"
  "${CODEX_HUB_SKILLS_DIR:-$HOME/.codex-hub/skills}"
)
CHECK=0

for arg in "$@"; do
  case "$arg" in
    --check) CHECK=1 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

for entry in "${SOURCES[@]}"; do
  IFS='|' read -r sname url repo <<< "$entry"
  if [ ! -d "$repo/.git" ]; then
    mkdir -p "$(dirname "$repo")"
    git clone --quiet "$url" "$repo"
  fi
  before=$(git -C "$repo" rev-parse --short HEAD)
  git -C "$repo" pull --quiet --ff-only
  after=$(git -C "$repo" rev-parse --short HEAD)
  echo "upstream $sname: $before -> $after"
done

# Every skill dir from every source, as "name|path". Fail on a name clash
# before anything is written.
SKILLS=()
seen=$'\n'
for entry in "${SOURCES[@]}"; do
  IFS='|' read -r sname _ repo <<< "$entry"
  for src in "$repo"/skills/*/; do
    [ -d "$src" ] || continue
    name=$(basename "$src")
    case "$seen" in
      *$'\n'"$name|"*)
        other=${seen#*$'\n'"$name|"}
        other=${other%%$'\n'*}
        echo "error: skill '$name' is shipped by both $other and $sname" >&2
        exit 1
        ;;
    esac
    seen="$seen$name|$sname"$'\n'
    SKILLS+=("$name|$src")
  done
done

# Linux has sha256sum; macOS has shasum. Same output format, same hashes.
if command -v sha256sum >/dev/null 2>&1; then SHA=(sha256sum); else SHA=(shasum -a 256); fi

tree_hash() {
  (cd "$1" && find . -type f -print0 | sort -z | xargs -0 "${SHA[@]}" | "${SHA[@]}" | cut -d' ' -f1)
}

mkdir -p "$STATE"

for skill in "${SKILLS[@]}"; do
  name=${skill%%|*}
  src=${skill#*|}
  new=$(tree_hash "$src")

  for target in "${TARGETS[@]}"; do
    if [ ! -d "$target" ]; then
      echo "skip     $name -> $target (folder missing)"
      continue
    fi

    dest="$target/$name"
    slug=$(printf '%s' "$target" | "${SHA[@]}" | cut -c1-12)
    record="$STATE/$slug-$name"

    if [ ! -e "$dest" ]; then
      action=install
    else
      cur=$(tree_hash "$dest")
      recorded=$(cat "$record" 2>/dev/null || true)
      if [ "$cur" = "$new" ]; then
        action=current
      elif [ -n "$recorded" ] && [ "$cur" = "$recorded" ]; then
        action=update
      else
        action=local-edit
      fi
    fi

    if [ "$CHECK" = 0 ]; then
      case "$action" in
        install|update)
          rm -rf "$dest"
          mkdir -p "$dest"
          cp -a "$src/." "$dest/"
          printf '%s\n' "$new" > "$record"
          ;;
        current)
          printf '%s\n' "$new" > "$record"
          ;;
      esac
    fi

    printf '%-10s %-20s %s\n' "$action" "$name" "$target"
  done
done

if [ "$CHECK" = 1 ]; then
  echo "(check only: nothing was written)"
fi
