---
description: Start an Expiro session by verifying workspace location, reading AGENTS.md and docs/STATE.md, checking git status, restating hard rules, and waiting.
---

# Start Session Workflow

Execute these checks in Windows PowerShell 5.1 before making any edits or running mutations.

## Steps

1. Verify the workspace root is `D:\fluter\Expriova` (folder typo is intentional — never rename):

```powershell
Get-Location
```

If `Get-Location` is not `D:\fluter\Expriova`, STOP immediately and report the mismatch. Never use stale `A:\` or `a:\` paths.

2. Read the canonical project guide and current verification state:
   - `AGENTS.md`
   - `docs/STATE.md`

3. Inspect the Git working tree and recent history:

```powershell
git status
git log --oneline -3
```

4. Restate the active hard rules from `AGENTS.md` (do not create duplicate rule files), summarize the current branch and working-tree status, and note what is verified versus `UNVERIFIED`.

5. Wait for the user's explicit instructions before editing files, switching branches, or running builds.
