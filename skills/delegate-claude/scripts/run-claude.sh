#!/usr/bin/env bash
# Run a whole task in Claude Code, headless. Used by the delegate-claude skill.
#
#   run-claude.sh --model M --effort E --speed fast|standard
#                 [--branch B | --dir D] [--subagents] [--read-only]
#                 [--resume SESSION_ID]  < brief.md
#
#   --model      opus | fable | sonnet, or a full id like claude-opus-5-5
#   --effort     low | medium | high | xhigh | max
#   --speed      fast (fast mode, extra usage; Opus only) | standard
#   --branch B   run in the task worktree for branch B (created if missing,
#                from the HEAD of --dir), next to the repo per git-workflow
#   --dir D      run in D as it is (default: current directory)
#   --subagents  let Claude use its own subagents (sets TLN_SUBAGENTS=1)
#   --read-only  plan mode (investigate, plan, review)
#   --resume ID  continue an earlier session; run it with the same --dir/--branch
#
# The brief comes on stdin. Prints the run folder, the session id, the
# working directory, the final message, and `git status --short`.
set -euo pipefail

model="" effort="" speed="" dir="$PWD" branch="" subagents=0 resume=""
mode="auto"

die() { echo "run-claude: $*" >&2; exit 2; }
while [ $# -gt 0 ]; do
  case "$1" in
    --model)     model=${2:?}; shift 2 ;;
    --effort)    effort=${2:?}; shift 2 ;;
    --speed)     speed=${2:?}; shift 2 ;;
    --dir)       dir=${2:?}; shift 2 ;;
    --branch)    branch=${2:?}; shift 2 ;;
    --subagents) subagents=1; shift ;;
    --read-only) mode="plan"; shift ;;
    --resume)    resume=${2:?}; shift 2 ;;
    -h|--help)   sed -n '2,20p' "$0"; exit 0 ;;
    *)           die "unknown option: $1" ;;
  esac
done
[ -n "$model" ]  || die "--model is required (never rely on the config default)"
[ -n "$effort" ] || die "--effort is required"
case "$speed" in
  fast)     fast=true ;;
  standard) fast=false ;;
  *)        die "--speed must be fast or standard" ;;
esac
if [ -n "${TLN_BRIDGE:-}" ]; then
  echo "run-claude: TLN_BRIDGE is set, so this is already a bridged child." >&2
  echo "run-claude: do the work yourself instead of delegating it back." >&2
  exit 3
fi
command -v claude >/dev/null || die "claude CLI not found"
command -v python3 >/dev/null || die "python3 not found (needed to read Claude's JSON)"

# Same side as the caller: a hub Codex calls the hub Claude.
case "${CODEX_HOME:-}" in
  *-hub) export CLAUDE_CONFIG_DIR="$HOME/.claude-hub" ;;
  *)     unset CLAUDE_CONFIG_DIR ;;
esac

# Task worktree: <repo-parent>/<repo>-worktrees/<branch>, as in git-workflow.
if [ -n "$branch" ]; then
  repo_root=$(git -C "$dir" worktree list --porcelain | sed -n '1s/^worktree //p')
  [ -n "$repo_root" ] || die "$dir is not in a git repository"
  existing=$(git -C "$repo_root" worktree list --porcelain |
    awk -v b="branch refs/heads/$branch" '/^worktree /{p=substr($0,10)} $0==b{print p}')
  wt="$(dirname "$repo_root")/$(basename "$repo_root")-worktrees/$branch"
  if [ -n "$existing" ]; then
    dir=$existing
  elif git -C "$repo_root" show-ref --verify --quiet "refs/heads/$branch"; then
    git -C "$repo_root" worktree add "$wt" "$branch" >&2
    dir=$wt
  else
    start=$(git -C "$dir" rev-parse HEAD)
    git -C "$repo_root" worktree add -b "$branch" "$wt" "$start" >&2
    dir=$wt
  fi
fi
cd "$dir"

run_dir=$(mktemp -d "${TMPDIR:-/tmp}/delegate-claude.XXXXXX")
cat > "$run_dir/brief.md"
[ -s "$run_dir/brief.md" ] || die "empty brief on stdin"
log="$run_dir/events.jsonl"

args=(-p --model "$model" --effort "$effort"
  --permission-mode "$mode"
  --settings "{\"fastMode\": $fast}"
  --output-format stream-json --verbose)
[ "$subagents" = 1 ] || args+=(--disallowedTools Agent)
[ -n "$resume" ] && args+=(--resume "$resume")

echo "run folder: $run_dir"
echo "working dir: $dir"
echo "claude: model=$model effort=$effort speed=$speed mode=$mode subagents=$subagents"
echo "live log: tail -f $log"

set +e
env TLN_BRIDGE=1 TLN_SUBAGENTS="$subagents" \
  claude "${args[@]}" < "$run_dir/brief.md" > "$log" 2> "$run_dir/stderr.log"
rc=$?
set -e

python3 - "$log" "$run_dir/final.md" <<'PY'
import json, sys
log, out = sys.argv[1], sys.argv[2]
session, result = None, None
for line in open(log, encoding="utf-8", errors="replace"):
    try:
        e = json.loads(line)
    except ValueError:
        continue
    session = e.get("session_id") or session
    if e.get("type") == "result":
        result = e
print("claude session:", session)
if result:
    print("result: %s, %s turns, $%.2f" % (
        result.get("subtype"), result.get("num_turns"), result.get("total_cost_usd") or 0))
    open(out, "w", encoding="utf-8").write(result.get("result") or "")
PY
echo "exit code: $rc"
echo "----- final message -----"
if [ -s "$run_dir/final.md" ]; then cat "$run_dir/final.md"; echo; else tail -20 "$run_dir/stderr.log"; fi
if git rev-parse --git-dir >/dev/null 2>&1; then
  echo "----- git status --short ($dir) -----"
  git status --short
fi
exit "$rc"
