# Tweede Brein Windows SMB setup

Public setup guide for mounting a Tweede Brein user worktree on Windows through Tailscale + SMB.

## Security note

This repository is public. Do not add passwords, recovery codes, tokens, or public credential exports here.

Credential sources:

- Org-only Google Sheet: https://docs.google.com/spreadsheets/d/1gBuq7Bja3RwJZyynvPZda2UW_sASagDru59F2l2qTB4/edit
- Sheet access policy: `bouwbureaunederland.nl` reader access, no public link sharing
- Sheet tabs:
  - `Brein SMB Logins`: SMB passwords and sync/MCP bearer tokens
  - `Brein Onboarding`: share paths, Windows/Obsidian steps, user status
  - `Brein Sync & MCP`: endpoints, MCP tools, auth model, conflict behavior
  - `Admin Runbook`: server paths, admin commands, policy rules
- Vault fallback: https://vault.manndigital.nl
- Max Vault item: `Samba brein-max foxtrot`

Never paste values from the sheet or Vaultwarden into tickets, chat, screenshots, commits, or public docs.

## Server facts

- Server host: `foxtrot`
- Tailscale IP: `100.99.128.30`
- SMB access is restricted to localhost and Tailscale `100.*` clients.
- Users mount only their own share, e.g. `brein-max`, `brein-ian`, `brein-tim`.
- Shares point to `/srv/tweede-brein/users/<user>`, not directly to `main`.
- Current tuned `brein-max` profile:
  - `oplocks = yes`
  - `level2 oplocks = yes`
  - `kernel oplocks = no`
  - `sync always = no`
  - `strict sync = yes`

## 1. Install Tailscale on Windows

PowerShell:

```powershell
winget install Tailscale.Tailscale
```

Open Tailscale, sign in with the approved BBNL/tailnet account, and confirm the machine appears in the tailnet.

Check connectivity:

```powershell
tailscale status
tailscale ping foxtrot
```

If MagicDNS does not resolve `foxtrot`, use the fixed Tailscale IP `100.99.128.30`.

## 2. Mount the SMB share

For Max:

```powershell
net use Z: \\100.99.128.30\brein-max /user:mann /persistent:yes
```

Use the password from Vaultwarden item `Samba brein-max foxtrot`.

Pattern for other users:

```powershell
net use Z: \\100.99.128.30\brein-ian /user:ian /persistent:yes
net use Z: \\100.99.128.30\brein-tim /user:tim /persistent:yes
```

## 3. Smoke-test read/write

```powershell
Set-Content Z:\.smb-test.md "windows write"
Get-Content Z:\.smb-test.md
```

## 4. Performance smoke-test

```powershell
Measure-Command {
  New-Item -ItemType Directory -Force Z:\.smb-perf-test | Out-Null
  1..100 | ForEach-Object {
    Set-Content "Z:\.smb-perf-test\$_.md" "$_"
  }
}
```

This is a smoke test, not a benchmark. SMB over WAN/Tailscale has roundtrip overhead for many small files.

## 5. Disconnect/remount

Disconnect:

```powershell
net use Z: /delete
```

Remount:

```powershell
net use Z: \\100.99.128.30\brein-max /user:mann /persistent:yes
```

## Do not

- Do not expose SMB to the public internet.
- Do not put credentials or credential-sheet links in this public repo.
- Do not run Git inside the SMB-mounted folder as a normal workflow.
- Do not mount another user's share.

## Future option: local Git sync agent

If SMB latency becomes the blocker for Windows users, the next architecture option is a local Windows Git-sync agent:

1. Windows edits a local clone/worktree.
2. A Windows filesystem watcher (`FileSystemWatcher`, `ReadDirectoryChangesW`, Watchman, or Chokidar) debounces changes.
3. The agent runs Git status/diff as source of truth, then commits/pushes/pulls.
4. Server-side `brain-sync` converges the user worktree with `main` and Outline.

This avoids SMB roundtrips for small files, but needs productized conflict handling, retries, logs, and Windows service/task installation before replacing SMB.
