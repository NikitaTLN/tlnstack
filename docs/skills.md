# Skills

Four sources, all installed into the same skill folders.

## Personal (this repo)

Installed by `tlnstack` into every skill folder (linked on Linux and macOS,
copied on Windows).

| Skill | Say | What it does |
| --- | --- | --- |
| `canvas` | "Canvas", "агентство" | Central T3 chat coordinates delegated workers; see [Canvas](canvas.md). |
| `git-workflow` | "git workflow", "ship it" | Full branch, worktree, commit, push, PR, merge, release flow, with the done-check. |
| `redo` | "redo" | Redo, refactor, or redesign a PR or the current work. |
| `browser-report` | "browser report" | A styled standalone HTML report in `~/reports`, opened in the browser. |
| `tstack-sync` | "update tstack" | Checks and applies upstream `t3dotgg/tstack` and `heydamir/unslop` updates. |
| `tlnstack-sync` | "update tlnstack", "sync my stack" | Checks and applies this repo's files and skills. |
| `ask-codex` | "ask codex" | Claude calls Codex headless (`codex exec`) for a second opinion, review, or task. |
| `ask-claude` | "ask claude" | Codex calls Claude headless (`claude -p`). The mirror of `ask-codex`. See [`claude-codex.md`](claude-codex.md). |
| `delegate-codex` | "делегируй кодексу", "let codex do it" | Claude hands a whole task to Codex; asks for model, effort, and speed if not given. |
| `delegate-claude` | "делегируй клоду", "let claude do it" | Codex hands a whole task to Claude. The mirror of `delegate-codex`. |

## t3dotgg/tstack (third-party)

Theo's skills, cloned to `~/.local/share/tstack` and installed by `tstack-sync`.

`full-send`, `full-stop`, `council`, `sol-loop`, `file-pr`, `babysit-pr`,
`takeover`, `modernize`, `leaving-pr-comments`.

`file-pr` is used by default for every PR. `babysit-pr` watches one when asked.
Personal settings for these (council members, PR style) live in
`agents/AGENTS.md`, so the skills can be updated without losing them.

## heydamir/unslop (third-party)

UI de-slop skill for vibecoded UI. Cloned to `~/.local/share/unslop` and
installed by `tstack-sync`, next to Theo's skills.

| Harness | Say |
| --- | --- |
| Claude Code | `/unslop` |
| Codex | `$unslop` |

Its optional snapshot and story scripts need Playwright and ffmpeg in the
target project. Licensed CC BY 4.0; credit Damir Sokolovsky.

## Matt Pocock library (third-party)

27 engineering skills at `~/.local/share/mattpocock-skills/skills`
(`engineering/` and `productivity/`). Not picker entries; read the `SKILL.md`
on demand. `engineering/ask-matt/SKILL.md` routes by situation. The installed
`AGENTS.md` describes the triggers.

## Claude plugin skills

Synced by the Claude plugin system into `~/.claude/skills/synced`: `apple-design`,
`built-in-browser`, `chrome-browser`, `computer-use`, `deep-research`, `docs`,
`docx`, `google-workspace`, `import-memory`, `morning`, `odessa-surzhyk`, `pdf`,
`pptx`, `skill-creator`, `xlsx`. Managed by the plugin marketplace, not by
tlnstack.

## Omarchy skills

`diagnose-crash` and `omarchy` are symlinks into
`~/.local/share/omarchy/default/agents/skills`. Installed with Omarchy, not by
tlnstack.

## Updating

On Linux, `tlnstack` links each harness file and skill to this repo, so an edit
in the repo is live: commit and push, and other Linux machines pick it up with
`git pull`. `tlnstack sync` is still the installer for a fresh machine or for
forcing a refresh.

```bash
tlnstack --check     # show what would change
tlnstack             # install / refresh (link on Linux, copy on Windows)
tlnstack --copy      # force copies instead of links
tstack-sync.sh --check   # check the third-party tstack and unslop skills
```

See `docs/new-machine.md` for installing every source on a fresh machine.
