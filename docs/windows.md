# Windows

How to set up a Windows machine. It replaces the macOS-specific steps of
[`macos.md`](macos.md); the projects, staged files, and T3 settings are the same
and live in [`projects.md`](projects.md). First done on `desktop-rhpcebo`
(Windows 11, x64) on 2026-11-24.

**No CLI proxy here either.** Sign in natively; skip every `-hub` step.

## Traps

| Trap | What happens | What to do |
| --- | --- | --- |
| **Claude desktop app is a packaged (MSIX) app** | Anything its agent shell writes under `AppData` goes to a private copy that other apps and terminals don't see. The home folder, the registry `Path`, and `~/.claude` are not affected. | Keep tools in the home folder with the variables below. Run installers that write to `AppData` (T3 Code) from Explorer. |
| **`bash` is WSL** in PowerShell | Scripts run in the wrong system. | Use Git Bash, or the `.cmd` launchers the bootstrap writes. |
| **`ln -s` copies** in Git Bash | A copied `tlnstack` can't find its repo. | The bootstrap writes launchers instead. |
| **CRLF checkouts** | Broken scripts, and installed copies that differ. | `.gitattributes` keeps LF here; the bootstrap clones skill sources with LF. |
| **`python3` is a Store stub** | Skills and setups fail. | The bootstrap adds a forwarder to `python`. |
| **260-character paths** | TLN2Code worktrees fail with "Filename too long". | `restore-projects` sets `core.longpaths`. |
| **New variables need a new process** | Apps that were already open keep the old `PATH`. A mise shim without `MISE_DATA_DIR` quietly installs a second copy under `AppData`. | Restart the app. In an agent shell that is older than the variables, set them by hand first. |

## 1. Tools

```powershell
scoop install git mise jq rustup          # or winget
[Environment]::SetEnvironmentVariable('MISE_DATA_DIR', "$HOME\.local\share\mise", 'User')
[Environment]::SetEnvironmentVariable('MISE_STATE_DIR', "$HOME\.local\state\mise", 'User')
[Environment]::SetEnvironmentVariable('MISE_CACHE_DIR', "$HOME\.cache\mise", 'User')
[Environment]::SetEnvironmentVariable('VP_HOME', "$HOME\.vite-plus", 'User')
[Environment]::SetEnvironmentVariable('GH_CONFIG_DIR', "$HOME\.config\gh", 'User')
[Environment]::SetEnvironmentVariable('CLAUDE_CODE_GIT_BASH_PATH', "$HOME\scoop\apps\git\current\bin\bash.exe", 'User')
```

Put `~\.local\bin` and `~\.local\share\mise\shims` first on the user `Path`, then
open a new terminal. Also needed: `gh`, Python 3, and Tailscale.

TLN2Code needs the C++ tools (about 4 GB to download, 10 GB installed, UAC prompt):

```powershell
winget install --id Microsoft.VisualStudio.2022.BuildTools -e --override "--passive --wait --norestart --add Microsoft.VisualStudio.Workload.VCTools --add Microsoft.VisualStudio.Component.VC.Tools.x86.x64 --add Microsoft.VisualStudio.Component.VC.Runtimes.x86.x64.Spectre --add Microsoft.VisualStudio.Component.Windows11SDK.26100 --includeRecommended"
rustup target add x86_64-pc-windows-msvc
irm https://vite.plus/ps1 | iex
```

## 2. Staged files from the Pi

There is no rsync; use tar over SSH from Git Bash. Check the host key against the
one Tailscale publishes (`tailscale status --json`, `sshHostKeys`) before trusting it.

```bash
mkdir -p ~/migration
ssh pi@raspberrypi 'tar -C migration -chf - .' | tar -xf - -C ~/migration --skip-old-files
M=~/migration; mkdir -p ~/Projects ~/Documents ~/.config/mise ~/.t3/userdata
cp -an $M/onlydrafts-website-handoff ~/Projects/
cp -an $M/Codex ~/Documents/
cp -an $M/ObsidianVault $M/reports ~/
cp -an $M/Pictures/. ~/Pictures/
cp -an $M/newideas.md $M/overlayfeatureidea.md ~/
cp -an $M/config.toml ~/.config/mise/
cp -an $M/t3-settings/. ~/.t3/userdata/      # before T3 Code's first launch
mise install
```

`tar -h` turns the symlinks in `reports/` into files. Compare `sha256sum` on both
sides before relying on the copy, and leave the Pi copy in place.

## 3. Sign-ins, tlnstack, projects

```bash
gh auth login --git-protocol https --web && gh auth setup-git
claude auth login
codex login
cd ~/Projects/tlnstack && ./scripts/bootstrap.sh
restore-projects --check --setup --worktrees
restore-projects --setup --worktrees
```

Then restore the [Git preferences](projects.md#git-preferences) and check the
[local Git work](projects.md#4-local-git-work).

## 4. T3 Code (TLN2Code)

```powershell
cd ~\Projects\t3code
vp run dist:desktop:win:x64
```

The installer lands in `release\`. It is unsigned, so SmartScreen warns. **Start it
from Explorer**, so T3 Code gets the current `PATH` and lands in the real `AppData`.

On 2026-11-24 the build stopped with `Windows packaged payload contains 90 files;
expected at most 80`. The limit is upstream's, for installer speed; the cause is not
known. `chore/windows-payload-limit` in TLN2Code adds
`T3CODE_DESKTOP_WINDOWS_PAYLOAD_FILE_LIMIT` (default 80). With it set to `100` the
build passes, including the check that starts the packaged server.

After installing, add the projects and scripts from
[`projects.md`](projects.md#t3-code-projects-to-add-on-the-mac) and link the Pi.

## 5. Verify

```bash
tlnstack --check && tstack-sync --check
restore-projects --check --worktrees
claude auth status --text && codex login status
```

Then run the bridge check in [`claude-codex.md`](claude-codex.md#verify). From the
Claude desktop app, unset the inherited `CLAUDE*` and `ANTHROPIC*` variables first;
otherwise the test uses the app's sign-in instead of the CLI's. For Codex → Claude
with the sandbox on, the call needs network and `~/.claude`:
`codex exec -s workspace-write -c sandbox_workspace_write.network_access=true --add-dir ~/.claude`.
