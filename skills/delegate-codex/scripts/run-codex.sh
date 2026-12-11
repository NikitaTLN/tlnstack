#!/usr/bin/env bash
# Run a whole task in Codex, headless. Used by the delegate-codex skill.
#
#   run-codex.sh --model M --effort E --speed fast|standard
#                [--branch B | --dir D] [--subagents] [--read-only]
#                [--resume SESSION_ID]  < brief.md
#
#   --model      Codex model id, e.g. gpt-6.2-sol, gpt-6.3-astra
#   --effort     low | medium | high | xhigh | max | ultra
#   --speed      fast (priority tier, ~2x, more usage) | standard
#   --branch B   run in the task worktree for branch B (created if missing,
#                from the HEAD of --dir), next to the repo per git-workflow
#   --dir D      run in D as it is (default: current directory)
#   --subagents  let Codex use its own subagents (sets TLN_SUBAGENTS=1)
#   --read-only  read-only sandbox (investigate, plan, review)
#   --resume ID  continue an earlier session; run it with the same --dir/--branch
#
# The brief comes on stdin. Prints the run folder, the session id, the
# working directory, the final message, and `git status --short`.
set -euo pipefail

model="" effort="" speed="" dir="$PWD" branch="" subagents=0 resume=""
sandbox="workspace-write"

die() { echo "run-codex: $*" >&2; exit 2; }
while [ $# -gt 0 ]; do
  case "$1" in
    --model)     model=${2:?}; shift 2 ;;
    --effort)    effort=${2:?}; shift 2 ;;
    --speed)     speed=${2:?}; shift 2 ;;
    --dir)       dir=${2:?}; shift 2 ;;
    --branch)    branch=${2:?}; shift 2 ;;
    --subagents) subagents=1; shift ;;
    --read-only) sandbox="read-only"; shift ;;
    --resume)    resume=${2:?}; shift 2 ;;
    -h|--help)   sed -n '2,20p' "$0"; exit 0 ;;
    *)           die "unknown option: $1" ;;
  esac
done
[ -n "$model" ]  || die "--model is required"
[ -n "$effort" ] || die "--effort is required"
case "$speed" in
  fast)     tier="priority" ;;
  standard) tier="default" ;;
  *)        die "--speed must be fast or standard" ;;
esac
if [ -n "${TLN_BRIDGE:-}" ]; then
  echo "run-codex: TLN_BRIDGE is set, so this is already a bridged child." >&2
  echo "run-codex: do the work yourself instead of delegating it back." >&2
  exit 3
fi
command -v codex >/dev/null || die "codex CLI not found"

# Same side as the caller: a hub Claude calls the hub Codex.
case "${CLAUDE_CONFIG_DIR:-}" in
  *-hub) export CODEX_HOME="$HOME/.codex-hub" ;;
  *)     unset CODEX_HOME ;;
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

run_dir=$(mktemp -d "${TMPDIR:-/tmp}/delegate-codex.XXXXXX")
cat > "$run_dir/brief.md"
[ -s "$run_dir/brief.md" ] || die "empty brief on stdin"
log="$run_dir/events.jsonl"
out="$run_dir/final.md"

args=(--json -o "$out"
  -c "model=\"$model\""
  -c "model_reasoning_effort=\"$effort\""
  -c "service_tier=\"$tier\""
  -c "sandbox_mode=\"$sandbox\"")
[ "$sandbox" = "workspace-write" ] &&
  args+=(-c "sandbox_workspace_write.network_access=true")
[ "$subagents" = 1 ] || args+=(--disable multi_agent)
git rev-parse --git-dir >/dev/null 2>&1 || args+=(--skip-git-repo-check)

echo "run folder: $run_dir"
echo "working dir: $dir"
echo "codex: model=$model effort=$effort speed=$speed sandbox=$sandbox subagents=$subagents"
echo "live log: tail -f $log"

set +e
if [ -n "$resume" ]; then
  env TLN_BRIDGE=1 TLN_SUBAGENTS="$subagents" \
    codex exec resume "${args[@]}" "$resume" - < "$run_dir/brief.md" > "$log" 2> "$run_dir/stderr.log"
else
  env TLN_BRIDGE=1 TLN_SUBAGENTS="$subagents" \
    codex exec "${args[@]}" - < "$run_dir/brief.md" > "$log" 2> "$run_dir/stderr.log"
fi
rc=$?
set -e

session=$(grep -o '"thread_id":"[^"]*"' "$log" | head -1 | cut -d'"' -f4 || true)
echo "codex session: ${session:-$resume}"
echo "exit code: $rc"
echo "----- final message -----"
if [ -s "$out" ]; then cat "$out"; echo; else tail -20 "$run_dir/stderr.log"; fi
if git rev-parse --git-dir >/dev/null 2>&1; then
  echo "----- git status --short ($dir) -----"
  git status --short
fi
exit "$rc"
