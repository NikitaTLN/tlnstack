---
name: delegate-codex
description: Hand a whole task to Codex (OpenAI) and let it do the work end to end, from Claude Code or the Claude desktop app. Codex plans, edits, runs checks, and may use its own subagents; Claude only briefs it, launches it, reviews the result, and reports. Asks which model, effort, and speed to use when the prompt doesn't say. Use when the user says "delegate to codex", "let codex do it", "codex, do the whole thing", "run this in codex", "делегируй кодексу", "пусть кодекс сделает", "отдай задачу кодексу", or names a Codex model (Sol, Astra) for a task. For a quick second opinion or a review, use ask-codex instead.
---

# delegate-codex

Codex does the whole task. You (Claude) are the dispatcher: you pin down the
settings, write the brief, launch Codex headless with the bundled script,
review what it did, and report. You don't implement the task yourself, and
you don't fix Codex's work by hand: you send it back to Codex.

The mirror skill is `delegate-claude` (Codex hands a task to Claude).
`ask-codex` is the lighter cousin for opinions and reviews.

## 1. Guards

- If `TLN_BRIDGE` is set in your environment, you are already a bridged
  child. Don't delegate back. Do the work yourself.
- In T3 Code, when `delegate_task` is available, use it with a Codex target
  and the same settings, so the child shows up in T3 Code.

## 2. Settings: read them from the prompt, ask for the rest

Three settings decide the run. Look for each one in the user's message first:

| Setting | Values | Words that set it |
| --- | --- | --- |
| Model | `gpt-6.2-sol`, `gpt-6.2-astra` (others by exact id) | "sol", "astra", "gpt-6.2-…", "соль", "астра" |
| Effort | `low`, `medium`, `high`, `xhigh`, `max`, `ultra` | "high", "xhigh", "max effort", "на максимум", "высокое усилие" |
| Speed | `fast` (priority tier, about 2x, uses more of the plan) or `standard` | "fast", "fast mode", "быстро", "приоритет" / "standard", "обычная скорость", "не спеша" |

For every setting the prompt does **not** name, ask the user before anything
runs. Ask all missing ones at once, in a single question with your harness's
structured question tool (in Claude Code, `AskUserQuestion`; one question per
missing setting). Without such a tool, ask in one short message with numbered
choices and wait. Use these choices, recommended one first:

- **Model:** `GPT-6.2 Sol` (Recommended) · `GPT-6.2 Astra`
- **Effort:** `high` (Recommended) · `xhigh` (complex, multi-step work) ·
  `max` · `medium` (small, clear tasks)
- **Speed:** `Standard` (Recommended) · `Fast` (about 2x faster, uses more of
  the ChatGPT Pro limit)

The user can always type another value (for example `ultra` effort). Don't ask
about anything the prompt already settled, and never guess a missing setting
silently: the point of the skill is that the user picks.

Two more choices have defaults; ask only if the prompt is unclear about them:

- **Subagents:** on by default (`--subagents`). Off if the user says
  "no subagents" / "без сабагентов".
- **Where Codex works:** a new task worktree (`--branch <type>/<slug>`) when
  the task changes code in a git repo. The current checkout (`--dir .`) when
  the repo's own `AGENTS.md`/`CLAUDE.md` says to work on `main` directly (a
  dotfiles repo like tlnstack), when the user says "here" / "в этой папке",
  or for a read-only task (`--read-only`, for "investigate", "plan",
  "audit", nothing to change). A new worktree starts from the current `HEAD`,
  so uncommitted changes in this checkout are not in it: say so if there are
  any.

## 3. Write the brief

Codex sees the repo, not this conversation. The brief has to stand alone.
Put the user's task in **verbatim**, then add what only you know. Keep it
short; Codex will read the code itself.

```markdown
You are the executor for this task. The user handed it to you through
the delegate-codex skill. Do it end to end: investigate, implement, run the
project's checks, fix what fails, and finish only when it is done or truly
blocked.

## Task (the user's words)
<verbatim prompt, minus the settings words>

## Context from the caller
- Working directory: <path> (<worktree on branch X from <base>> | <current checkout>)
- Already known or decided: <facts from the conversation that matter>
- Constraints: <what must not change, deadlines, style, tests to run>

## Rules
- Read the repo's AGENTS.md / CLAUDE.md first. They win over this brief.
- TLN_BRIDGE=1 is set: you are the executor. Don't call Claude, ask-claude,
  delegate-claude, or Canvas, and don't hand the task on.
- Subagents: <allowed: TLN_SUBAGENTS=1. Use your own subagents for
  independent parts; you integrate and verify their work. | not allowed>
- Don't commit, push, open PRs, or touch other branches or worktrees. The
  caller reviews your diff and commits.
- No secrets in files or output. Stay inside the working directory.
- You can't ask the user anything. When a choice is ambiguous, take the
  most reasonable option, note it, and keep going.

## Final message
- Status: done | partial | blocked
- What changed (files, one line each)
- How you verified it (commands and results)
- Decisions you made for the user
- What is left, if anything
```

If the user asked for a commit or a PR, still keep that out of Codex's
hands: you do it after review, with `git-workflow` and `file-pr`.

## 4. Launch

The script sits next to this file: `scripts/run-codex.sh` in this skill's
directory. It picks the native or hub config, makes the worktree, sets
`TLN_BRIDGE=1`, runs `codex exec` with the chosen model, effort, and speed,
keeps a live JSON log, and prints the session id, the final message, and
`git status`.

```bash
brief=$(mktemp)
cat > "$brief" <<'EOF'
<the brief>
EOF
bash "<skill-dir>/scripts/run-codex.sh" \
  --model gpt-6.2-sol --effort high --speed standard \
  --branch feat/short-slug --subagents < "$brief"
```

- Real tasks take minutes to an hour. Run the command in the background
  (`run_in_background` in Claude Code) and wait for the exit notification.
  Don't poll and don't `sleep`.
- Tell the user in one line that Codex is on it, with the model, effort,
  speed, and the working directory. The script prints a `tail -f` line for
  the live log if they want to watch.
- The call needs network and writes to `~/.codex`. If the shell is
  sandboxed, ask to run it unsandboxed.
- Exit code 3 means the loop guard fired. Exit code 2 is a bad argument;
  fix it and rerun.

## 5. Review, then follow up in the same session

When it finishes, check the work like any other worker's:

1. Read the final message. Check it against the diff (`git -C <dir> diff`,
   plus `git status` for new files). Don't take "done" on faith.
2. Run the project's quick checks (tests, lint, build) if Codex didn't, or
   if its claims look off.
3. If something is wrong or missing, send it back to the **same** session
   with a short, concrete follow-up instead of fixing it yourself:

```bash
printf '%s\n' "<what is wrong, where, what done looks like>" |
  bash "<skill-dir>/scripts/run-codex.sh" --model <same> --effort <same> \
  --speed <same> --branch <same> [--subagents] --resume <codex-session-id>
```

Two follow-up rounds at most. After that, report what is still open and
ask the user how to proceed.

## 6. Report

Open with the answer: done, partial, or blocked, in one or two sentences.
Then a short summary:

| Item | Value |
| --- | --- |
| Codex | model, effort, speed, subagents on/off |
| Where | worktree path and branch, or the checkout |
| Session | id (for later follow-ups) |
| Changed | files, one line each |
| Verified | what Codex ran, what you checked yourself |

Say which parts are Codex's claims and which you confirmed. Add your own
view where you disagree with its choices. Then the next step: usually commit
and PR via `git-workflow` / `file-pr` after the user's go-ahead. Don't remove
the worktree unless asked.
