# alias

Portable shell configuration for zsh and bash — aliases, git shortcuts, Raspberry Pi helpers, and a directory jump function.

## Install (one line)

```bash
curl -fsSL https://raw.githubusercontent.com/refap3/alias/master/install.sh | bash
```

Clones a shallow copy (no history) into `~/alias` and runs `deploy.sh`.

## Update

### Update all repos at once

```bash
superupdate
```

Updates every installed local repo — alias, deb, dockersource, macscp, mdedit, marcujump, claudeCode — in one command. Silently skips any repo not present on the current node, then runs each repo's install/deploy step. For macscp and mdedit, pip deps are only reinstalled if `requirements.txt` changed. Prints a summary: `updated N  skipped N  failed N`.

| Flag | Behaviour |
|------|-----------|
| _(none)_ | Default: alias/deb fetched shallow (depth=1); the rest pulled normally |
| `-full` | All repos converted to full history (unshallow); already-full repos unaffected |
| `-shallow` | All repos set to depth=1 (last commit only) |

## Install and wipe repos

`superinstall` and `superwipe` share one picker. Both print a numbered list of every known repo — `alias`, `deb`, `dockersource`, `macscp`, `mdedit`, `marcujump`, `claudeCode` (cloned to `~/claudeExperiments`), `epubtrans` — mark the installed ones with `[inst]`, and flag platform-restricted repos (`deb` is Linux-only, `macscp` is macOS-only):

```
  1) alias           [inst]  /Users/rainers/alias
  2) deb               -     /Users/rainers/deb  (linux only)
  3) dockersource    [inst]  /Users/rainers/dockersource
```

Pick with numbers (`1 3 5`, commas allowed) or `all`; empty cancels.

### superinstall

```bash
superinstall [-full|-shallow]
```

Runs each picked repo's one-line installer (downloaded to a temp file and executed with a real stdin, so interactive installers like deb's still prompt). Repos without a one-line installer are cloned, then their root `install.sh` is run if present (dockersource exempt — its installers are per-container). Already-installed repos are skipped — use `superupdate` to update those.

| Flag | Behaviour |
|------|-----------|
| _(none)_ | Own clones are shallow (depth=1); installer-driven repos keep whatever depth their installer used |
| `-full` | Full git history (unshallows what an installer cloned shallow) |
| `-shallow` | Reduce the installed repo to depth=1 |

### superwipe

```bash
superwipe
```

Lists every path to be deleted — the repo directory plus what it deployed (alias: `~/.zshrc`, `~/.bashrc`, `~/.gitalias.zsh`, `~/.jump.sh`, `~/.ssh/config`; macscp/mdedit: their `~/.local/bin` launchers) — then requires typing `WIPE` to confirm. Anything else aborts without deleting.

Wiping `alias` removes the shell config that provides `superwipe` itself — the re-install command is printed afterwards.

## Update individual repos

| Command | Repo | Post-pull step |
|---------|------|----------------|
| `alu` | alias | re-runs `deploy.sh` |
| `dbu` | deb | — |

Both commands check for unpushed local commits before overwriting and prompt for confirmation if any are found.
| `bash ~/macscp/update.sh` | macscp | pip deps |
| `bash ~/mdedit/update.sh` | mdedit | pip deps |

`alu` is available once the repo is deployed. Or manually:

```bash
git -C ~/alias pull && bash ~/alias/deploy.sh
```

## Test a clean install

Wipe the repo and deployed dotfiles, then re-run the installer:

```bash
cd ~
rm -rf ~/alias ~/.zshrc ~/.bashrc
curl -fsSL https://raw.githubusercontent.com/refap3/alias/master/install.sh | bash
```

Or use `superwipe` (pick `alias`) followed by the one-line installer.

## Quick start (manual)

```bash
git clone https://github.com/refap3/alias ~/alias
cd ~/alias
./deploy.sh
```

`deploy.sh` auto-detects your shell and symlinks dotfiles directly under `~/`. Open a new shell (or `source ~/.zshrc`) to activate.

## Deploy options

```bash
./deploy.sh [--shell zsh|bash] [--home | --path <dir>]
```

| Option | Description |
|--------|-------------|
| `--shell zsh\|bash` | Shell to configure (auto-detected if omitted) |
| `--home` | Symlink rc file and helpers directly under `~/` (default) |
| `--path <dir>` | Create `<dir>`, symlink all dotfiles into it, then link rc from `~/` |

**Examples:**

```bash
# Auto-detect shell, symlink from ~/
./deploy.sh

# Explicit zsh, symlink from ~/
./deploy.sh --shell zsh --home

# Bash with a named dotfiles folder
./deploy.sh --shell bash --path ~/dotfiles
```

Existing regular files (e.g. `~/.zshrc`) are backed up with a timestamp before being replaced.

## First-time setup on a new machine

```bash
sudo apt install git -y          # Debian/Ubuntu — skip on macOS
git clone https://github.com/refap3/alias ~/alias
~/alias/deploy.sh
source ~/.zshrc     # or source ~/.bashrc
```

## Files

| File | Purpose |
|------|---------|
| `.zshrc` | zsh config — sets `DOTFILES`, loads alias files, defines `j` jump function |
| `.bashrc` | bash config — sets `DOTFILES` via `readlink`, loads alias files |
| `alias.zsh` | General aliases (`up`, `home`, `cls`, `dt`, `aalias`, `ddd`, etc.) |
| `gitalias.zsh` | Git shortcuts (auto-loaded at login, unload with `sl`) |
| `raspberryalias.zsh` | SSH/SFTP aliases for Raspberry Pi hosts and Windows PCs |
| `synologyalias.zsh` | SSH/SFTP aliases for Synology NAS (fixed host, user pipi) |
| `jump.sh` | Directory jump function (`j`) and Claude Code session jump (`jcc`) |
| `install.sh` | One-line installer — clones the repo to `~/alias` (or `$ALIAS_DIR`) and runs `deploy.sh` |
| `deploy.sh` | Install script — 4 variants: zsh/bash × home/custom |
| `__aareadme.txt` | Plain-text usage notes for `deploy.sh` |
| `ssh_config` | SSH client config, symlinked to `~/.ssh/config` |
| `nwtools` | Interactive network troubleshooting menu (Mac + Pi); run as `nw` |
| `stripocean.py` | Remove OceanofPDF branding from EPUB files (`soc`) |
| `nwtools_testplan.md` | Test plan for `nwtools` |
| `synologyalias_testplan.md` / `synologyalias_testreport.md` | Test plan and report for `synologyalias.zsh` |
| `*.ps1`, `tests/` | PowerShell port and its Pester tests — see [PowerShell](#powershell) |
| `man/man1/alias.1` | Man page — `man alias` (available once alias.zsh is sourced) |

Separate repos installed by `superinstall`:

| Repo | Purpose |
|------|---------|
| `~/epubtrans` | Translate EPUBs into another language, or condense them (`epubtrans`) |

## Naming convention

Every alias follows the pattern **`<hw><action>[<addr>]`**:

| Part | Values | Meaning |
|------|--------|---------|
| **hw** | `ra` | Raspberry Pi |
| | `mc` | Mac |
| | `pc` | Windows PC |
| | `sy` | Synology NAS |
| **action** | `p` | SSH interactive session *(heritage: PuTTY)* |
| | `pp` | SSH, no key (password auth) |
| | `c` | Run command(s) via SSH |
| | `w` | SFTP interactive session *(heritage: WinSCP)* |
| | `wl` | SFTP — list directory |
| | `wg` | SFTP — get (download) |
| | `wu` | SFTP — put (upload) |
| | `wmk` | SFTP — mkdir |
| | `wrm` | SFTP — rm |
| **addr** | *(none)* | `192.168.1.<octet>` — by IP last octet |
| | `v` | `<host>.ssb8.local` — Vienna DNS |
| | `a` | `<host>.pi.hole` — Aigen DNS |

> `mc` uses `<name>.local` (Bonjour) — no octet/v/a suffix.  
> `sy` has a fixed host (`192.168.1.116`) — no address suffix.

### Completeness matrix

```
        octet            v (.ssb8.local)    a (.pi.hole)       fixed
──────────────────────────────────────────────────────────────────────
ra  p   rap              rapv               rapa
    pp  rapp             rappv              rappa
    c   rac              racv               raca
    w   raw              rawv               rawa
    wl  rawl             rawlv              rawla
    wg  rawg             rawgv              rawga
    wu  rawu             rawuv              rawua
    wmk rawmk            rawmkv             rawmka
    wrm rawrm            rawrmv             rawrma

pc  p   pcp              pcpv               pcpa             pcp203cv  pcs203cv
    c   pcc              pccv               pcca
    w   pcw              pcwv               pcwa
    wl  pcwl             pcwlv              pcwla
    wg  pcwg             pcwgv              pcwga
    wu  pcwu             pcwuv              pcwua
    wmk pcwmk            pcwmkv             pcwmka
    wrm pcwrm            pcwrmv             pcwrma

mc  p                                                  mcp <name>.local
    c                                                  mcc <name>.local
    w                                                  mcw <name>.local
    v (screen sharing)                                 mcv <name>.local

sy  p                                                  syp
    pp                                                 sypp
    c                                                  syc
    w                                                  syw
    wl                                                 sywl
    wg                                                 sywg
    wu                                                 sywu
    wmk                                                sywmk
    wrm                                                sywrm
```

**Intentional gaps:**
- `pc` has no `pp` (no-key SSH) — Windows uses key auth exclusively
- `mc` has no `wl/wg/wu/wmk/wrm` — Macs are peer machines; Finder/VS Code preferred for file transfer

## Aliases

**General** (auto-loaded on shell start):

| Command | Description |
|---------|-------------|
| `up` | `cd ..` |
| `home` / `hom` | `cd ~` |
| `sdf` | `pwd` |
| `md` / `rd` | `mkdir` / `rmdir` |
| `mov` / `move` | `mv` |
| `cls` | Clear screen |
| `d` | List files only (no dirs), including hidden: name, date modified, human-readable size |
| `dd` | List only directories in current dir, including hidden |
| `aalias <name>` | Show definition of any alias or function |
| `alh` | One-line help for every alias and function (parsed from source comments) |
| `x` | Open current directory in Finder |
| `np <file>` | Open file in TextEdit |
| `ia` | Network info (`ifconfig`) |
| `dt [dir]` | List files created/modified today (default: current dir) |
| `ff <name> [dir]` | Find file by name (skips hidden dirs; default: current dir) |
| `fff <name> [dir]` | Find file by name (includes hidden; default: current dir) |
| `psfe [dir]` | Count files by extension, sorted by count (default: current dir) |
| `psfed [dir]` | List empty directories (default: current dir) |
| `psfed -d [dir]` | Delete empty leaf directories |
| `psfed -dr [dir]` | Delete empty directories recursively until none remain |
| `sshfp` | Show fingerprints of all `~/.ssh` key pairs (private + public) to verify they match |
| `mch` | Show Mac-to-Mac alias reference |
| `mcv <name>` | Open Screen Sharing → `<name>.local` (e.g. `mcv mm`) |
| `mcp <name>` | SSH → `rainers@<name>.local` using private key (e.g. `mcp mm`, `mcp mb`) |
| `mcw <name>` | SFTP → `rainers@<name>.local` using private key (e.g. `mcw mm`, `mcw mb`) |
| `mcc <name[,name]> <cmd>` | Run command on one or more Macs by `.local` name (e.g. `mcc mm,mb uptime`) |
| `tree [dir]` | Display full file/folder tree from current (or given) directory |
| `tree -u [dir]` | Same, with human-readable sizes on each node |
| `tree -h [dir]` | Include hidden (dot) files and folders |
| `tree -t [dir]` | Top-level directories only, each with its full recursive total size (incl. hidden content) |
| `tree -tz [dir]` | Same as `-t`, sorted by size ascending (largest last) |
| `fr` | Free disk space on the filesystem containing the current directory |
| `treed [dir]` | Display directory-only tree |
| `treed -h [dir]` | Directory-only tree including hidden dirs |
| `treed -j [dir]` | Directory tree and add all dirs to `~/.jumplocations` |
| `loop <cmd>` | Repeat a command every 2s, clearing screen each time (ESC or Ctrl-C to stop) |
| `loop <n>s <cmd>` | Same with custom wait (e.g. `loop 5s ls`) |
| `loop <cmd> + <cmd>` | Run multiple commands per cycle (e.g. `loop ls + pwd`) |
| `loop "<cmd>;<cmd>"` | Same using quoted semicolons (e.g. `loop "ls;pwd"`) |
| `loopk [<n>s] <cmd>` | Like `loop` but keeps output — no clear screen between runs |
| `cpu` | System dashboard: CPU, OS, mem, disk, net, Docker, uptime (brief by default) |
| `cpu -v` | Same info in full section-by-section view |
| `htop` | Run htop; on Linux, installs it via apt-get first if missing (never installs on macOS) |
| `vsc [path]` | **Mac:** open VS Code. **Pi:** open VS Code on Mac with Remote SSH to this Pi |
| `dcu [folder]` | `docker compose up` (auto-detects plugin vs standalone; optional folder) |
| `dcud [folder]` | `docker compose up -d` (detached; optional folder) |
| `dcd [folder]` | `docker compose down` (optional folder) |
| `dcde [folder]` | `docker compose down` + remove all images, volumes, networks, orphans, then delete leftover files in the folder: `.env`, bind-mount sources (e.g. `./data`, `./config.yml`) and, in a git repo, every untracked/ignored file (`git clean -dx`). Lists everything and asks `yes` first; never touches the compose file or anything outside the folder; retries with `sudo` for root-owned data dirs |
| `dcinfo [-v] [name]` | List containers (running and stopped); optional `name` is a substring/regex filter. Without `-v`: one line per container (name, status, image, ports). With `-v`: full `docker inspect` output |
| `dclog [name] [nn]` | Show last `nn` lines of logs for containers matching `name` (all containers if omitted; default 10 lines; `0` = full log). If first arg is an integer, it is used as `nn` and all containers are shown |
| `dru` | Pick a container → `docker start -a` (attached/foreground) |
| `drud` | Pick a container → `docker start` (detached) |
| `drd` | Pick a running container → `docker stop` |
| `drde` | Pick a container → stop, remove container + volumes, optionally remove image |
| `drinfo [-v] [name]` | Same as `dcinfo` — list containers (plain docker equivalent) |
| `div [-s\|-c] [-r\|-x] [--sort KEY] [name]` | Live docker TUI (refreshes every 5s): one line per container with name, type (standalone/compose), state, CPU%, mem, net I/O, image. Keyboard: `s/c/a` type filter, `r/x/b` state filter, `n/t/i/u` sort, `d` dig (ports/mounts/env/resources), `l` logs (last 20), `m` manipulate → pick container → start/stop/restart (compose: whole stack), `SPACE` refresh, `h/?` help, `q/ESC` quit. Pass a container name for one-shot full inspect |
| `db [choice]` | Open the deb interactive menu (`~/deb/menu`); optional choice arg (e.g. `db b`). Silently skipped if not installed |
| `piv [hosts_file]` | Launch the terminal ping monitor (`~/deb/pinginfoview`). Queries `192.168.1.203` for `ssb8.local` (→Vienna) and `192.168.1.198` for `pi.hole` (→Aigen); falls back to `hosts.txt`. Uses `dig`→`nslookup`→`/dev/tcp` so detection works without `dnsutils`. Pass an explicit path to override. Prints install instructions if deb repo is missing |

**Mac Screen Sharing setup** (one-time, run on the remote Mac if Remote Management blocks VNC):

```bash
sudo /System/Library/CoreServices/RemoteManagement/ARDAgent.app/Contents/Resources/kickstart \
  -activate -configure -access -on -privs -all -users rainers \
  -clientopts -setvnclegacy -vnclegacy yes -setvncpw -vncpw <password>
```

Then connect with `mcv <name>` using the VNC password set above (not the Mac login password).

**Raspberry Pi** (auto-loaded, key read from `~/.ssh/id_rsa`):

| Command | Description |
|---------|-------------|
| `rap <octet>` | SSH → `pi@192.168.1.<octet>` with key |
| `rapp <octet>` | SSH → `pi@192.168.1.<octet>` without key |
| `rapv <host>` | SSH → `pi@<host>.ssb8.local` with key |
| `rapa <host>` | SSH → `pi@<host>.pi.hole` with key |
| `raphav` | SSH → `root@hassio.ssb8.local` port 22222 with key |
| `raphaa` | SSH → `root@hassio.pi.hole` port 22222 with key |
| `rap59cv` | SSH → Pi .59 Vienna via Cloudflare tunnel (`ssh59.deprec.uk`) |
| `rap168ca` | SSH → Pi .168 Aigen via Cloudflare tunnel (`ssh168.cfaig2vie.uk`) |
| `raphacv` | SSH → HA Vienna via Cloudflare tunnel (`ssh32.deprec.uk`) port 22222 |
| `raphaca` | SSH → HA Aigen via Cloudflare tunnel (`ssh5.cfaig2vie.uk`) port 22222 |
| `rac <octet> <cmd>` | Run command on Pi by IP octet (or comma-separated list) |
| `racv <host> <cmd>` | Run command on Pi by `.ssb8.local` hostname |
| `raca <host> <cmd>` | Run command on Pi by `.pi.hole` hostname |
| `raw <octet>` | SFTP → `pi@192.168.1.<octet>` with key |
| `rawv <host>` | SFTP → `pi@<host>.ssb8.local` with key |
| `rawa <host>` | SFTP → `pi@<host>.pi.hole` with key |
| `rawpv <host>` / `rawpa <host>` | SFTP → `pi@<host>.ssb8.local` / `pi@<host>.pi.hole` without key (password) |
| `rawh` | Show Pi SFTP one-liner help |
| `raauth <octet>` | Add Mac's `id_rsa.pub` to Pi's `authorized_keys` + write `MAC_USER` to Pi's `.bashrc` |
| `racpub <octet>` | Copy `id_rsa.pub` to `pi@192.168.1.<octet>:~/.ssh/` |
| `racpri <octet>` | Copy `id_rsa`, `id_ed25519`, `id_ed25519.pub` to `pi@192.168.1.<octet>:~/.ssh/` and `chmod 600` |
| `vscr <octet> [path]` | Open VS Code with Remote SSH to `pi@192.168.1.<octet>` |
| `vscrv <host> [path]` | Open VS Code with Remote SSH to `pi@<host>.ssb8.local` |
| `vscra <host> [path]` | Open VS Code with Remote SSH to `pi@<host>.pi.hole` |
| `rah` | Show this alias reference |

**SSH key setup for a new Pi** (run from Mac, using password auth):

```bash
raauth 59    # adds Mac's public key to Pi .59's authorized_keys + writes MAC_USER to Pi .bashrc
racpri 59    # copies Mac's private key to Pi .59 (needed for Pi-to-Pi SSH and vsc)
```

After `raauth`, `rap <octet>` works from the Mac. After `racpri`, the Pi can also SSH into other Pis that have been set up with `raauth`.

**Cloudflare tunnel from a Pi** — `rap59cv` and `rap168ca` use `cloudflared access ssh` as an SSH ProxyCommand. The Mac has `cloudflared` via Homebrew. Any Pi that needs to call these aliases (e.g. Pi 168 Aigen connecting to Pi 59 Vienna) must also have `cloudflared` installed:

```bash
# aarch64 / arm64 (Pi 3/4/5 running 64-bit OS):
curl -fsSL https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-arm64.deb \
  -o /tmp/cloudflared.deb && sudo dpkg -i /tmp/cloudflared.deb

# armv7 / 32-bit OS:
curl -fsSL https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-arm.deb \
  -o /tmp/cloudflared.deb && sudo dpkg -i /tmp/cloudflared.deb
```

Check architecture first with `uname -m` (`aarch64` = arm64, `armv7l` = arm).

**VS Code Remote SSH** (`vsc` from a Pi, or `vscr`/`vscrv`/`vscra` from the Mac):

- **From Mac:** `vscr 52` opens VS Code connected to Pi 52 at `/home/pi`.
- **From Pi:** type `vsc` (or `vsc /some/path`) — it reverse-SSHes to the Mac and opens VS Code with a Remote SSH session pointing at the Pi.

Prerequisites:
1. Mac **Remote Login** enabled: System Settings → General → Sharing → Remote Login → ON
2. Run `raauth <octet>` from the Mac for each Pi (adds Mac key to Pi + writes `MAC_USER` to Pi's `.bashrc`)
3. Run `racpri <octet>` from the Mac for each Pi (copies private key to Pi so it can reverse-SSH back)

```bash
# One-time setup per Pi (from Mac, password auth):
raauth 52    # authorize Mac key on Pi + set MAC_USER
racpri 52    # copy private key to Pi

# Then from Pi 52 (via rap 52):
vsc          # opens VS Code on Mac → Remote SSH → Pi 52:/home/pi
vsc ~/myproject  # opens a specific folder
```

**Windows PCs** (SSH, key `~/.ssh/id_ed25519`, domain `ssb8`, user `rainer`):

| Command | Description |
|---------|-------------|
| `pcp <octet>` | SSH → `192.168.1.<octet>`, start interactive `pwsh` (loads `$profile.CurrentUserAllHosts`) |
| `pcpv <host>` | SSH → `<host>.ssb8.local`, start interactive `pwsh` (loads `$profile.CurrentUserAllHosts`) |
| `pcpa <host>` | SSH → `<host>.pi.hole`, start interactive `pwsh` (loads `$profile.CurrentUserAllHosts`) |
| `pcp203cv` | SSH → `ssh203.deprec.uk` (PC .203 Vienna) via Cloudflare tunnel, start interactive `pwsh` |
| `pcs203cv` | SSH → `ssh203.deprec.uk` (PC .203 Vienna) via Cloudflare tunnel, plain shell |
| `pcc <octet> <cmd>` | Run PowerShell command on Windows PC by IP octet (comma-separated for multiple) |
| `pccv <host> <cmd>` | Run PowerShell command on Windows PC by `.ssb8.local` hostname |
| `pcca <host> <cmd>` | Run PowerShell command on Windows PC by `.pi.hole` hostname |
| `pcw <octet>` | SFTP → `rainer@192.168.1.<octet>` with key |
| `pcwv <host>` | SFTP → `rainer@<host>.ssb8.local` with key |
| `pcwa <host>` | SFTP → `rainer@<host>.pi.hole` with key |
| `pcwl[v\|a] <host> [dir]` | List remote directory |
| `pcwg[v\|a] <host> <remote> [local]` | Download file/dir (scp -r) |
| `pcwu[v\|a] <host> <local> [remote]` | Upload file/dir (scp -r) |
| `pcwmk[v\|a] <host> <dir>` | Create directory on Windows PC |
| `pcwrm[v\|a] <host> <path>` | Remove file on Windows PC (confirms first) |
| `pcwh` | Show Windows PC SFTP one-liner help |

**First-time setup on Windows Server (OpenSSH + key auth):**

Run these commands **on the Windows Server** (in an elevated PowerShell):

```powershell
# 1. Install OpenSSH Server (Windows Server 2019+ / Win 10 1809+)
Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
Start-Service sshd
Set-Service -Name sshd -StartupType 'Automatic'

# 2. Set PowerShell 7 as the default shell for SSH sessions
New-ItemProperty -Path "HKLM:\SOFTWARE\OpenSSH" `
    -Name DefaultShell `
    -Value "C:\Program Files\PowerShell\7\pwsh.exe" `
    -PropertyType String -Force

# 3. Allow SSH through the firewall (usually added automatically, verify):
Get-NetFirewallRule -Name 'OpenSSH-Server-In-TCP'

# 4. Add the Mac's public key to authorized_keys
#    For regular users — place in the user's profile:
$key = "paste-your-id_ed25519.pub-content-here"
$sshDir = "$env:USERPROFILE\.ssh"
New-Item -ItemType Directory -Force -Path $sshDir | Out-Null
Add-Content -Path "$sshDir\authorized_keys" -Value $key

#    For Administrator — the system reads from a fixed path instead:
#    C:\ProgramData\ssh\administrators_authorized_keys
#    File must be owned by SYSTEM or Administrators and not writable by others.

# 5. Fix permissions on authorized_keys (Windows SSH requires strict ACL)
icacls "$sshDir\authorized_keys" /inheritance:r /grant "${env:USERNAME}:(R)" /grant "SYSTEM:(R)"
```

**Copy the Mac's public key to Windows from the Mac:**

```bash
# Print your public key — paste it into the Windows PowerShell step above
cat ~/.ssh/id_ed25519.pub
```

**First-time setup on a new Mac for Windows PCs:**

1. Install PowerShell 7:
   ```bash
   curl -L -o /tmp/pwsh.pkg "https://github.com/PowerShell/PowerShell/releases/download/v7.6.0/powershell-7.6.0-osx-arm64.pkg"
   sudo installer -pkg /tmp/pwsh.pkg -target /
   ```

2. Generate (or copy) the ed25519 key pair:
   ```bash
   # Generate a new key (if not already present):
   ssh-keygen -t ed25519 -C "rainers@mac" -f ~/.ssh/id_ed25519

   # Or copy from an existing Mac (e.g. mm):
   ssh mm "mkdir -p ~/.ssh && chmod 700 ~/.ssh"
   scp ~/.ssh/id_ed25519 ~/.ssh/id_ed25519.pub mm:~/.ssh/
   ssh mm "chmod 600 ~/.ssh/id_ed25519"
   ```

3. Add the key to the macOS keychain:
   ```bash
   ssh-add --apple-use-keychain ~/.ssh/id_ed25519
   ```

4. Verify `~/.ssh/config` has a host-specific entry for each Windows host to override the Pi wildcard:
   ```
   Host es.ssb8.local
       IdentityFile ~/.ssh/id_ed25519
   ```
   Without this, the `*.ssb8.local` wildcard would use `id_rsa` instead.

> **Note:** `pcc`/`pccv`/`pcca` pipe PowerShell commands to `pwsh` via SSH (non-interactive).
> `pcp`/`pcpv`/`pcpa` SSH to the Windows PC, launch interactive `pwsh`, and source `$profile.CurrentUserAllHosts`.
> Both require the Windows SSH server's default shell to be set to `pwsh.exe` (step 2 above).

**Synology NAS** (auto-loaded, host `192.168.1.116`, user `pipi`, key `~/.ssh/id_rsa`):

| Command | Description |
|---------|-------------|
| `syp` | SSH into Synology (with key) |
| `sypp` | SSH into Synology (password, no key) |
| `syc <cmd>` | Run command on NAS via stdin pipe to bash |
| `syw` | Interactive SFTP session |
| `sywl [dir]` | List remote directory (default: `~`) |
| `sywg <remote> [local]` | Download file/dir (scp -r; default local: `.`) |
| `sywu <local> [remote]` | Upload file/dir (scp -r; default remote: `~`) |
| `sywmk <dir>` | Create directory on NAS |
| `sywrm <path>` | Remove file on NAS (confirms first) |
| `syauth` | Add Mac's `id_rsa.pub` to NAS + configure passwordless sudo (two password prompts) |
| `syh` | Show Synology alias help |

**First-time setup on a new Synology** (run from Mac, password auth):

```bash
syauth    # step 1: adds Mac key to authorized_keys; step 2: sets up passwordless sudo
```

After `syauth`, `syp` and `syc` work without a password.

> **Note:** Synology's default login shell is `/bin/sh` (ash). The `.bashrc` in this repo is written to be sourced from ash without errors. Do not edit `/etc/passwd` directly — DSM manages it and manual edits break SSH auth. To change the shell, use DSM Control Panel or the `admin` account with `chsh`.

**Git** (auto-loaded at login — `sl` to unload, `gital` to reload, `gal` to list):

| Command | Description |
|---------|-------------|
| `gs` | `git status` + fetch + diff current branch vs its upstream (fallback: default branch vs origin) |
| `gps` | Push to default branch with tags |
| `gdm` | Diff current branch vs its upstream (fallback: default branch vs origin) |
| `gl` | Log with graph and all branches |
| `glo` | Log one-line |
| `ga` | `git add` |
| `gc` | `git commit -m` |
| `gac` | `git commit -a -m` |
| `gaca` | `git commit -a --amend` |
| `gch` | `git checkout` |
| `gb` | `git branch` |
| `gpl` | `git pull` |
| `gdi` | `git diff` |
| `gdt` | `git difftool` |
| `gk` | `gitk` |
| `gst` / `gstp` | Stash / stash pop |
| `gstrip` | Replace full local history with a single commit (files unchanged) |
| `gplstrip` | Pull latest files from remote without restoring history |
| `grestore` | Wipe local repo and re-clone fresh with full history from remote |

### Git history management

These three commands let you work with minimal local storage by stripping git history, while keeping the ability to get it back.

**Typical workflows:**

**Clone and immediately strip history** (read-only use, save disk space):
```bash
gcl https://github.com/user/repo
cd repo
gstrip        # squashes all history into one commit locally
```

**Update files after stripping** (no history pulled):
```bash
gplstrip      # fetches + resets to remote HEAD — history stays stripped
```

**Make changes and push** (need full history for this):
```bash
grestore      # wipes local folder, re-clones with full history
# edit files
gac "my change"
gps
gstrip        # strip again when done
```

**Commands explained:**

| Command | What it does | When to use |
|---------|-------------|-------------|
| `gstrip` | Creates an orphan branch with all current files as a single commit, deletes old branch — remote is untouched | After cloning, or after pushing, when you want minimal local storage |
| `gplstrip` | `git fetch` + `git reset --hard origin/<branch>` — updates files without pulling history | Routine updates on a stripped repo (like `dbu` equivalent) |
| `grestore` | Saves the remote URL, deletes the local folder, re-clones from remote | Before making changes that need to be pushed |

> **Note:** `gstrip` only affects your local repo. The remote always keeps full history. `grestore` is destructive — any uncommitted local changes will be lost.

**Shell management:**

| Command | Description |
|---------|-------------|
| `j <name>` | Jump to a previously-visited directory by partial name (several matches: numbered menu, Return alone cancels) |
| `j -d` | Remove current directory from jump cache |
| `j -dr` | Remove current directory and all subdirs from jump cache |
| `jcc <name>` | Jump to a named Claude Code session: cd to its dir, put `cdspr <id>` on the prompt; no name match → searches descriptions (see below) |
| `jcc -l [name]` / `jcc -d [name]` / `jcc -u [name]` | List named sessions / remove one from the session table / restore a removed one; add `-a` (e.g. `jcc -la`) to include unnamed sessions |
| `allal` | Reload all alias files from scratch |
| `sl` | Unload git aliases and reload shell profile |
| `gital` | Reload git aliases |
| `gal` | List all git aliases (was `gh` — renamed so the GitHub CLI keeps that name) |

---

## Claude Code Aliases

| Command | Description |
|---------|-------------|
| `cdsp` | Launch Claude Code with `--dangerously-skip-permissions` (bypasses all permission prompts) |
| `cdspr` | Same as `cdsp`, plus `--resume` to pick a previous session |
| `cdspcm` | Same as `cdsp`, with `CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1` set (experimental code mode) |
| `cdsprcm` | Same as `cdspr`, with `CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1` set (experimental code mode) |
| `csess` | Generate MD + interactive HTML session report for the current project (claudeExperiments), then open the HTML |
| `csessall` | Same as `csess` but covers all Claude Code projects on this machine |
| `csess -d [N]` | Limit report to last N days; `-d` alone = today only |
| `cmem` | Generate MD + interactive HTML config report (memory, skills, agents, commands, hooks, MCP, settings) for the current directory, then open the HTML |
| `cmemall` | Same as `cmem` but covers all Claude Code projects on this machine |
| `cmem DIR` | Report on `DIR` instead of the current directory |

### Session jump (`jcc`)

Name a session with `/rename` inside Claude Code; `jcc` finds it again later. Unnamed sessions are found by what they were about: when no session name matches, `jcc` searches the descriptions and prompts of all sessions.

```bash
jcc fing      # cd ~/dockersource, prompt now holds: cdspr 33543a77-...  (Enter to resume)
jcc "docker container"   # no name matches → searches descriptions/prompts (named + unnamed)
jcc           # numbered menu of all named sessions, newest first
jcc -l        # list only (named sessions)
jcc -la       # list all sessions, unnamed too (= jcc -l -a)
jcc -la docker   # all sessions whose name or description/prompts contain "docker"
jcc -d fing   # remove from table (pick from menu)
jcc -u        # restore a session removed with -d (pick from menu)
```

- Table `~/.jumpsessions` (TSV): session id, name (empty if never renamed), working directory, created, last modified, short description (Claude's AI title, else the first prompt), plus search text (all AI titles + first and last prompt). Synced from `~/.claude/projects/*/*.jsonl` on every call (unchanged transcripts skipped via mtime), so renames are picked up automatically — there is no rename hook in Claude Code.
- Partial name match is case-insensitive, named sessions only. Only if no name matches: every word of the query must appear in a session's description/search text (named or unnamed); `jcc` says it matched descriptions. No match at all → error; several → numbered menu like `j` (Return alone cancels silently).
- `jcc` alone and `jcc -l` show named sessions only; unnamed ones show as `(unnamed)` in fallback results.
- `-a` / `--all` adds unnamed sessions to `-l`, `-d` and the menu; a filter then matches by name or by every word in description/prompts. Flags combine in any order (`-la`, `-al`, `-l -a`); `-l`, `-d` and `-u` cannot be combined; unknown flags are an error, and only one search term is accepted (quote multi-word terms).
- zsh puts the command on the next prompt (`print -z`), not executed. bash prints it and copies it to the clipboard.
- Named rows stay after Claude Code prunes old transcripts (`cleanupPeriodDays`), shown as `[transcript gone]` — such sessions can no longer be resumed; remove them with `jcc -d`. Unnamed rows are dropped when their transcript goes.
- `jcc -d` stores the id in `~/.jumpsessions.ignore` so the next sync doesn't re-add it. `jcc -u [name]` shows the removed sessions (details read again from their transcripts; `[transcript gone]` if pruned) and takes the picked one off that list; the next sync adds it back.
- zsh/bash need `python3`. PowerShell (`jump.ps1`) has a native port with no python dependency and shares the same table; it puts the full `claude --dangerously-skip-permissions --resume <id>` on the prompt (no `cdspr` in PowerShell) via PSReadLine, otherwise prints it and copies it to the clipboard.

### Session reports (`csess` / `csessall`)

Reports are written to `~/.dotfiles/clinternal_sessions/sessions_YYYY-MM-DD_HHMM.{md,html}`.

The launcher opens whatever path the tool prints on its `HTML:` line, so the output
directory is defined only in `extract_sessions.py` — the alias never hardcodes it.

The HTML report includes per-session expand/collapse panels, a date-range filter, text search, and cost tracking.

**AI summaries** — each session gets a one-line description (summary bar) and a 3–5 sentence paragraph (expanded panel), generated by `claude-haiku-4-5-20251001` and cached in `~/.dotfiles/clinternal_sessions/summaries_cache.json`.

To enable summaries, save your Anthropic API key:
```bash
echo "sk-ant-..." > ~/.config/anthropic/api_key
chmod 600 ~/.config/anthropic/api_key
```
Or export `ANTHROPIC_API_KEY` in your environment. Pass `--no-summaries` to skip AI calls entirely:
```bash
csess --no-summaries
csessall --no-summaries
```

**Date filter** — `-d [N]` limits the report to sessions from the last N days. `-d` with no argument means today only:
```bash
csess -d 7          # last 7 days
csessall -d         # today only
csess -d 3 --no-summaries
```

### Config reports (`cmem` / `cmemall`)

Reports are written to `~/.dotfiles/clinternal_memory/config_YYYY-MM-DD_HHMM.{md,html}` by
`~/.dotfiles/tools/extract_config.py`. No API calls, no cost. As with `csess`, the launcher
opens the path the tool prints on its `HTML:` line rather than globbing a hardcoded directory.

Each report has one section per scope. The **global** scope is always included, followed by
the current project (`cmem`) or every project under `~/.claude/projects` (`cmemall`):

| Scope | What is collected |
|-------|-------------------|
| Global (`~/.claude`) | `CLAUDE.md`, `memory/*.md`, `skills/*/SKILL.md`, `agents/`, `commands/`, `settings.json`, `settings.local.json`, hook rules + hook scripts, permission rules, `mcp.json`, installed plugins, plugin marketplaces |
| Project | `CLAUDE.md`, `CLAUDE.local.md`, `~/.claude/projects/<slug>/memory/*.md`, `.claude/skills`, `.claude/agents`, `.claude/commands`, `.claude/settings*.json`, project hooks, permission rules, `.mcp.json`, session count |

Full file contents are embedded (collapsed by default in the HTML), so the report is a
complete snapshot of everything that steers Claude Code in that directory.

**Secrets are redacted** — JSON values under key names like `token`, `api_key`, `password`,
`secret`, `credential` are replaced with `«redacted»`, as are similar assignments and long
JWT/hex blobs found in Markdown and hook scripts. `${ENV_VAR}` placeholders are kept, since
they hold no secret.

The HTML report has expand/collapse-all buttons and a live text filter across paths, names
and file contents.

```bash
cmem                 # global + current directory
cmem ~/deb           # global + the ~/deb project
cmemall              # global + every known project
```

---

## EPUB Cleanup (`soc`)

Removes every trace of OceanofPDF branding from EPUB files — links, watermark pages, branded assets, OPF metadata, and the leftover empty markup. Standard library only, Python 3.8+.

```bash
soc book.epub                 # in place, keeps book.epub.bak
soc book.epub -o clean.epub   # write to a new file
soc *.epub --dry-run          # report only, change nothing
soc book.epub --no-backup     # no .bak copy
soc book.epub --keep-pages    # clean pages but never delete them
```

| Flag | Effect |
|------|--------|
| `-o <file>` | Write result to a new file instead of in place |
| `--dry-run` | Report what would change, write nothing |
| `--no-backup` | Skip the `.bak` copy when editing in place |
| `--keep-pages` | Clean watermark pages instead of deleting them |

---

## EPUB Translation and Summarising (`epubtrans`)

Translates an EPUB into another language — or condenses it — while leaving images, fonts, stylesheets and internal links byte-for-byte unchanged. Lives in its own repo at `~/epubtrans` — install it with `superinstall`. Needs `python3` with `lxml` and `requests`, and `ANTHROPIC_API_KEY` in the environment for the default engine.

```bash
epubtrans book.epub --dry-run                 # scope and cost estimate, spends nothing
epubtrans book.epub --sample 40 -o probe.epub # first 40 segments, to check tone
epubtrans book.epub -l de \
    --glossary terms.tsv \
    --context "Sachbuch, nuechterner Ton" -j 6
```

`--dry-run` prices the run at the rates of the model you picked, so comparing two models costs nothing. The model is part of the cache key, so switching means a full fresh pass.

`-o` is optional. Without it the output is named after what was done: `book.de.epub` for a translation, `book.summ-deep.epub` for a summary, `book.de.summ-deep.epub` for both. Parts that do not apply are left out, so two runs at different settings never overwrite each other.

| Flag | Effect |
|------|--------|
| `-l <lang>` | Target language (default `de`) |
| `-o <file>` | Output EPUB (optional — see the naming convention above) |
| `--dry-run` | Segment count, character count, token and cost estimate |
| `--sample <n>` | Translate only the first n segments |
| `--glossary <file>` | TSV/JSON term list, injected into the prompt as binding |
| `--context <text>` | One line on genre and register — large effect on tone |
| `--max-chars <n>` | Source characters per request |
| `-e <engine>` | `anthropic` (default), `libretranslate` (offline), `echo` (no-op) |
| `-m <model>` | Claude model. `claude-sonnet-5` (default), `claude-opus-5` for the best prose at ~2.5x the cost, `claude-haiku-4-5` for cheap drafts |
| `-j <n>` | Parallel requests; 4–8 is sensible |
| `--cache <file>` | Share one SQLite segment cache across runs |

Every segment is cached, so interrupted jobs resume and reruns are free. `verify.py` in the repo checks the output against the source for structural drift.

### Summarising

`--summarize` condenses the book instead of reproducing it in full. The value after it is how much of the text to **keep** — a level name or a number. Add `-l` and it summarises straight into the target language in one pass; leave `-l` off and the summary stays in the source language.

```bash
epubtrans book.epub --summarize                  # half the length  → book.summ-medium.epub
epubtrans book.epub --summarize deep -l de       # a third, German  → book.de.summ-deep.epub
epubtrans book.epub --summarize light --digest   # per chapter      → book.summ-digest-light.epub
```

| Flag | Effect |
|------|--------|
| `--summarize [amount]` | Condense. `light` keeps 67%, `medium` 50% (the default), `deep` 33%, or give a fraction such as `0.45` |
| `--digest` | Write one summary per chapter instead of shortening the prose in place |

Chapter headings, quotations, names, `alt` text and navigation documents are never summarised, so the table of contents keeps working — headings are found by what the TOC points at, not by assuming they are `<h1>` tags, because many books style them as ordinary paragraphs. Anything finer — tone, what to protect, what to cut first — goes in `--context` as a sentence, not a flag. Summaries are cached separately per setting, so re-running at the same one is free — but a summary run never reuses a translation run's prose, since a translation is not a compaction. Only headings, `alt` text and nav labels are shared, and only when both runs translate into the same language and are pointed at the same `--cache` file. A German summary is cheapest and reads best as one pass: `epubtrans book.epub --summarize deep -l de`. Check the result with `verify.py book.epub book.summ-deep.epub --summary --same-language`, which reports the compaction achieved and fails if any link target was lost.

Only `anthropic` and `echo` can summarise; `libretranslate` translates only.

---

## Network Tools (`nwtools`)

Interactive menu for network troubleshooting — Windows `ipconfig`/`arp` equivalents. Works on Mac (zsh) and Raspberry Pi (bash). Docker interfaces are automatically hidden on Pi.

```bash
~/alias/nwtools
```

| Choice | Tool | Description |
|--------|------|-------------|
| `1` | ipconfig | IPv4 addresses (real interfaces, docker hidden) |
| `i` | ipconfig v6 | IPv6 addresses |
| `2` | ipconfig /all | IPv4 full details: interfaces, routes, DNS |
| `j` | ipconfig /all v6 | IPv6 full details: interfaces, IPv6 routes, DNS |
| `3` | ipconfig /release | Release DHCP lease on active interface |
| `4` | ipconfig /renew | Renew DHCP lease on active interface |
| `5` | ipconfig /flushdns | Flush DNS cache |
| `6` | arp -a | Show ARP/neighbour table |
| `7` | arp -d | Clear ARP/neighbour table |
| `8` | ping gateway | Ping auto-detected default gateway |
| `9` | ping 8.8.8.8 | Internet connectivity check |
| `a` | traceroute | Trace route to host (mtr → traceroute → tracepath) |
| `b` | dns lookup | Query A/AAAA/MX/NS/TXT via dig / nslookup / host |
| `c` | routing table | Show routes (v4 + v6 on Linux) |
| `d` | connections | Active/listening ports (`ss -tulpn` / `netstat`) |
| `e` | external IP | Fetch public IP via ifconfig.me |
| `f` | port test | `nc -zv <host> <port>` |
| `g` | wifi info | Wireless interface details |
| `h` | wake-on-LAN | Send WOL magic packet |
| `k` | iface summary | One-line table: interface / state / IPv4 / IPv6 |
| `l` | bandwidth test | Gateway + internet latency, Cloudflare download speed |
| `0` | exit | |

Missing tools (nc, traceroute, etc.) show a clear error with `apt install` hint rather than silently failing.

---

## PowerShell

Functional equivalents of all major `alias.zsh` / `gitalias.zsh` / `raspberryalias.zsh` / `synologyalias.zsh` / `jump.sh` functions for **PowerShell 7+**, running on both Windows and macOS (`pwsh`).

### Files

| File | Contents |
|------|----------|
| `alias.ps1` | Navigation, file listing, tree, loop, Docker Compose, alh |
| `gitalias.ps1` | Git shortcuts + smart functions (gs, gps, gstrip, grestore) |
| `jump.ps1` | `j` jump function + `Set-Location` cache wrapper |
| `raspberryalias.ps1` | Pi SSH/SFTP + Windows PC SSH/SFTP helpers |
| `synologyalias.ps1` | NAS SSH/SFTP helpers |
| `deploy.ps1` | One-shot profile setup (dot-sources all `.ps1` files) |

### Install on a new Windows machine

**Prerequisites** (skip any already present):
```powershell
winget install Microsoft.PowerShell   # PS 7+ (if still on PS 5)
winget install Git.Git                # git
```

**With git:**
```powershell
git clone https://github.com/refap3/alias.git ~/alias
pwsh ~/alias/deploy.ps1
. $PROFILE.CurrentUserAllHosts
```

**Without git** (download zip):
```powershell
Invoke-WebRequest https://github.com/refap3/alias/archive/refs/heads/master.zip -OutFile alias.zip
Expand-Archive alias.zip ~
Rename-Item ~/alias-master ~/alias
pwsh ~/alias/deploy.ps1
. $PROFILE.CurrentUserAllHosts
```

**Verify:**
```powershell
tree ~/alias -u    # repo tree with sizes
j alias            # jump to ~/alias
alh                # show all function help
```

**Tests** (optional):
```powershell
Install-Module Pester -Force -Scope CurrentUser
Invoke-Pester ~/alias/tests/ -Output Detailed
```

### Install on macOS (pwsh)

```bash
# If not already cloned:
git clone https://github.com/refap3/alias.git ~/alias
# Then:
pwsh ~/alias/deploy.ps1
```

### One-off / manual source

```powershell
. ~/alias/alias.ps1
. ~/alias/gitalias.ps1
. ~/alias/jump.ps1
```

### Core functions (alias.ps1)

| Function | Description |
|----------|-------------|
| `up`, `hom`, `sdf`, `cls`, `lo` | Navigation: up, home, pwd, clear, exit |
| `md`, `rd`, `mov` | mkdir, rmdir, mv |
| `x` | Open current dir in Explorer (Windows) / Finder (macOS) |
| `np` | Open file in Notepad / TextEdit |
| `w` | Open file/URL in default app |
| `ia` | Network info (`ipconfig` / `ifconfig`) |
| `vsc` | Open VS Code |
| `d [filter]` | List files only, human-readable sizes |
| `dd [filter]` | List directories only |
| `dt [filter]` | List files/dirs modified today |
| `ff <pat> [dir]` | Find files recursively, skip hidden |
| `fff <pat> [dir]` | Find files recursively, include hidden |
| `fr` | Free/used/total for current drive |
| `psfe [dir]` | Count files by extension |
| `psfed [-d\|-dr] [dir]` | Find/delete empty directories |
| `sshfp` | Show SSH key fingerprints |
| `tree [dir] [-u] [-h] [-t] [-z]` | Directory tree with optional sizes/hidden/totals |
| `treed [dir] [-h]` | Directory-only tree |
| `loop [<n>s] <cmd> [+ <cmd>]` | Repeat command(s), clear screen; ESC stops |
| `loopk [<n>s] <cmd> [+ <cmd>]` | Like `loop` but keeps output |
| `dcu/dcud/dcd/dcde [dir]` | Docker Compose up/up-d/down/down+erase (incl. `.env` + leftover files) |
| `dcinfo [-v] [name]` | List containers |
| `dclog [name] [n]` | Show container logs |
| `dru/drud/drd/drde` | Docker run: pick container → start/start-d/stop/stop+erase |
| `drinfo [-v] [name]` | Same as `dcinfo` |
| `div [-s\|-c] [-r\|-x] [--sort KEY] [name]` | Live docker TUI: container overview + resource usage; keyboard filters/sort/dig/logs/manipulate(start/stop/restart) |
| `alh [filter]` | One-line help from comments in all `.ps1` files |

### Git (gitalias.ps1)

Same shortcuts as `gitalias.zsh`: `gi`, `gcl`, `ga`, `gc`, `gac`, `gch`, `gb`, `gm`, `gdi`, `gdin`, `gt`, `gl`, `glo`, `glf`, `glfp`, `grh`, `gre`, `gpl`, `gps`, `gf`, `gr`, `grs`, `gbl`, `gbis`/`gbir`/`gbig`/`gbib`, `gst`, `gstp`, `grl`, `gs`, `gdm`, `gstrip`, `gplstrip`, `grestore`.

Note: `gi`/`gc`/`gl` conflict with PS built-in aliases — these are removed automatically on load.

### Jump (jump.ps1)

| Function | Description |
|----------|-------------|
| `j <name>` | Jump to cached dir by partial name |
| `j -d` | Remove current dir from cache |
| `j -dr` | Remove current dir + subdirs from cache |
| `jcc <name>` | Jump to a named Claude Code session, falling back to description search (same table `~/.jumpsessions` as zsh/bash): cd to its dir, put `claude --dangerously-skip-permissions --resume <id>` on the prompt |
| `jcc -l [name]` / `jcc -d [name]` / `jcc -u [name]` | List named sessions / remove one from the table / restore a removed one; `-a` (e.g. `jcc -la`) includes unnamed sessions |
| `Set-Location` | Wrapped to auto-cache every visited dir |

### Remote helpers (raspberryalias.ps1 / synologyalias.ps1)

Same SSH/SFTP functions as the `.zsh` originals — uses OpenSSH (standard on Windows 10 1809+). `pcc203cv` is available for running PS commands on the Windows .203 server via Cloudflare tunnel.

### Platform splits

| Function | Windows | macOS pwsh |
|----------|---------|------------|
| `x` | `explorer .` | `open .` |
| `np` | `notepad` | `open -e` |
| `ia` | `ipconfig` | `ifconfig` |
| `w` | `Start-Process` | `open` |

### Test suite

```powershell
# Install Pester (one-off):
Install-Module Pester -Force -Scope CurrentUser

# Run all 55 tests:
Invoke-Pester ./tests/ -Output Detailed
```

55 tests across three files cover `alias.ps1` (29), `gitalias.ps1` (9), and `jump.ps1` (17).

### Run tests on remote Windows PC

```bash
# From Mac — upload tests and run via Cloudflare tunnel:
scp -r ~/alias rainer@ssh203.deprec.uk:alias
pcc203cv "cd alias; Install-Module Pester -Force -Scope CurrentUser; Invoke-Pester ./tests/ -Output Detailed"
```

### Not ported

`mcv` (Screen Sharing), `piv` (pinginfoview), `manr` (man pages), `db`/`dst` (deb repo scripts), `nwtools` (interactive menu), and Claude CLI aliases (`cdsp`, `csess`, `cmem`) are excluded — macOS-only or depend on unrelated repos.
