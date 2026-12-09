---
name: tstack-sync
description: Update the third-party skills (t3dotgg/tstack and heydamir/unslop) in Claude Code and Codex. Use when the user says "update tstack", "update unslop", "sync skills", or "check for skill updates".
---

# tstack-sync

Keeps the installed third-party skills in `~/.claude/skills` and
`~/.codex/skills` in step with their upstreams. The script is
`~/.local/share/tstack-sync/sync.sh`.

| Source | Upstream | Clone |
| --- | --- | --- |
| tstack | `t3dotgg/tstack` | `~/.local/share/tstack` |
| unslop | `heydamir/unslop` | `~/.local/share/unslop` |

Every skill under a source's `skills/` is installed. If two sources ship a
skill with the same name, the script stops before writing anything.

## Steps

1. Run the check first, so nothing is written:
   `~/.local/share/tstack-sync/sync.sh --check`
2. Show the user the result as a short table: skill, target, action.
   - `install`: a new skill, will be copied.
   - `update`: upstream changed and the local copy was untouched, will be replaced.
   - `current`: already matches upstream.
   - `local-edit`: the local copy was changed by the user. It is never overwritten.
3. If the user asked to update, run `~/.local/share/tstack-sync/sync.sh` without `--check`.
   Report the upstream commit range it printed for each source.

## Local edits

Theo's README says to edit these skills and keep personal settings in
`CLAUDE.md` or `AGENTS.md`. Do not overwrite a `local-edit` skill without asking.
If the user wants the upstream version, show `diff -r` between the local copy
and the clone's `skills/<name>` first, then ask before deleting the
local copy.

## Notes

- Upstream removals are not deleted from the skill folders. Mention them if the
  clone no longer has a skill that is installed.
- The clones are at `~/.local/share/tstack` and `~/.local/share/unslop`. Do not
  edit them. Edits there are reset by the next `git pull`.
