# macOS/zsh equivalents of ALIAS.DAT
# Sourced automatically by .zshrc / .bashrc via DOTFILES glob

# Man pages for local repos: man alias / man mdedit / man deb / man macscp / man dockersource
export MANPATH="$HOME/alias/man:$HOME/mdedit/man:$HOME/deb/man:$HOME/macscp/man:$HOME/dockersource/man${MANPATH:+:$MANPATH}"

# Detect OS once at source time for use in tree functions
[ "$(/usr/bin/uname 2>/dev/null)" = "Darwin" ] && _ALIAS_OS=darwin || _ALIAS_OS=linux

# Navigation
# Go up one directory level
alias up='cd ..'          # up = cd ..
# Go to home directory (equivalent of: home = cd \ on Windows)
alias hom='cd ~'         # home = cd \  (root on Windows = home on Mac)
# Go to home directory (equivalent of: home = cd \ on Windows)
alias home='cd ~'         # home = cd \  (root on Windows = home on Mac)

# Shell
# Exit current shell
alias lo='exit'           # lo = exit

# Open current directory in Finder (equivalent of: x = explorer /e, /root,%_cwd)
alias x='open .'

# Open file in TextEdit (equivalent of: np = notepad.exe)
alias np='open -e'

# Network info (equivalent of: ia = ipconfig /all)
alias ia='ifconfig'

# more ...
# Show current directory path (pwd)
alias sdf='pwd'
# Move file or directory (equivalent of: mov/move on Windows)
alias mov='mv'
# Move file or directory (equivalent of: mov/move on Windows)
alias move='mv'
# Remove directory (equivalent of: rd on Windows)
alias rd='rmdir'
# Make directory (equivalent of: md on Windows)
alias md='mkdir'
# List files only (no directories), including hidden: name, date modified, human-readable size
# Optional arg: filter by name, case-insensitive. No *: exact match. With *: wildcard (quote if needed: d '*py').
# Unquoted wildcards that shell-expands to multiple files are handled automatically.
d() {
  if [[ $# -eq 0 ]]; then
    ls -lpAh | grep -v / | awk 'NR>1 {name=""; for(i=9;i<=NF;i++) name=name (i>9?" ":"") $i; printf "%-30s  %s %s %-7s  %s\n", name, $6, $7, $8, $5}'
  elif [[ $# -eq 1 && "$1" == *\** ]]; then
    local re
    re=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed 's/\./\\./g; s/\*/.*/g')
    ls -lpAh | grep -v / | awk -v pat="^${re}$" 'NR>1 {name=""; for(i=9;i<=NF;i++) name=name (i>9?" ":"") $i; if(tolower(name) ~ pat) printf "%-30s  %s %s %-7s  %s\n", name, $6, $7, $8, $5}'
  else
    local re="" arg esc
    for arg in "$@"; do
      esc=$(printf '%s' "$arg" | tr '[:upper:]' '[:lower:]' | sed 's/\./\\./g')
      [[ -n "$re" ]] && re="${re}|"
      re="${re}^${esc}$"
    done
    ls -lpAh | grep -v / | awk -v pat="$re" 'NR>1 {name=""; for(i=9;i<=NF;i++) name=name (i>9?" ":"") $i; if(tolower(name) ~ pat) printf "%-30s  %s %s %-7s  %s\n", name, $6, $7, $8, $5}'
  fi
}

# Run Claude CLI with --dangerously-skip-permissions (skips all permission prompts)
alias cdsp='claude --dangerously-skip-permissions'
alias cdspr='claude --dangerously-skip-permissions --resume'
# Run cdsp with Claude Code's experimental code mode enabled
alias cdspcm='CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1 cdsp'
# Run cdspr (resume a session) with Claude Code's experimental code mode enabled
alias cdsprcm='CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1 cdspr'

# Run a Claude report tool, echo its output live, then open the HTML file it reports
_creport() {
    local out html
    out=$(python3 "$@" | tee /dev/stderr) || return
    html=$(printf '%s\n' "$out" | awk '/^HTML:/ {print $2}' | tail -1)
    if [ -z "$html" ] || [ ! -f "$html" ]; then
        echo "creport: no HTML report produced" >&2
        return 1
    fi
    open "$html"
}

# Session report for current project; --no-summaries skips AI descriptions; -d [N] limits to last N days (-d alone = today)
csess() {
    _creport ~/.dotfiles/tools/extract_sessions.py "$@"
}
# Session report for all projects; --no-summaries skips AI descriptions; -d [N] limits to last N days (-d alone = today)
csessall() {
    _creport ~/.dotfiles/tools/extract_sessions.py --all "$@"
}

# Claude config report (memory, skills, agents, commands, hooks, MCP, settings) for the current dir; optional DIR argument
cmem() {
    _creport ~/.dotfiles/tools/extract_config.py "$@"
}
# Same Claude config report but covering every project under ~/.claude/projects
cmemall() {
    _creport ~/.dotfiles/tools/extract_config.py --all "$@"
}

# Docker Compose — use plugin (docker compose) when available, fall back to standalone (docker-compose)
_dc() {
    if [ -f /etc/synoinfo.conf ]; then
        sudo /volume1/@appstore/Docker/usr/bin/docker-compose "$@"
    elif docker compose version >/dev/null 2>&1; then
        docker compose "$@"
    else
        docker-compose "$@"
    fi
}
# Resolve the compose file inside a directory (prefers docker-compose.yml, falls back to compose.yml)
_dc_file() {
    local d="${1:-.}"
    if [ -f "$d/docker-compose.yml" ]; then echo "$d/docker-compose.yml"
    elif [ -f "$d/compose.yml" ]; then echo "$d/compose.yml"
    else echo "$d/docker-compose.yml"
    fi
}
# dcu [folder]  — docker compose up
dcu()  { _dc -f "$(_dc_file "${1:-.}")" up; }
# dcud [folder]  — docker compose up -d (detached)
dcud() { _dc -f "$(_dc_file "${1:-.}")" up -d; }
# dcd [folder]  — docker compose down
dcd()  { _dc -f "$(_dc_file "${1:-.}")" down; }
# List files left behind in a compose folder (one absolute path per line):
#   - in a git repo: untracked + ignored files (.env, generated config, cloned sources, data dirs)
#   - always: .env and bind-mount sources inside the folder
# Never lists the folder itself, the compose file, or anything outside the folder.
_dc_leftovers() {
    local d="$1" f="$2" p
    {
        [ -e "$d/.env" ] && echo "$d/.env"
        _dc -f "$f" config 2>/dev/null | awk '
            /type: bind/                 { bind = 1; next }
            bind && /^[ \t]*source:/     { sub(/^[ \t]*source:[ \t]*/, ""); gsub(/"/, ""); print; bind = 0; next }
            /^[ \t]*- type:/             { bind = 0 }
            /^[ \t]*- \/[^:]*:/          { sub(/^[ \t]*- /, ""); sub(/:.*/, ""); print }
        '
        if git -C "$d" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
            git -C "$d" clean -ndx -- . 2>/dev/null | sed -n "s|^Would remove |$d/|p"
        fi
    } | sed 's|/$||' | sort -u | while IFS= read -r p; do
        case "$p" in
            "$f") ;;
            "$d"/*) [ -e "$p" ] && echo "$p" ;;
        esac
    done
}
# dcde [folder]  — docker compose down and erase: images, volumes, networks, orphans + leftover files (.env, data dirs, untracked)
dcde() {
    local _d _f _left _ans _p
    _d=$(cd "${1:-.}" 2>/dev/null && pwd -P) || { echo "dcde: no such folder: ${1:-.}" >&2; return 1; }
    _f=$(_dc_file "$_d")
    [ -f "$_f" ] || { echo "dcde: no compose file in $_d" >&2; return 1; }
    _left=$(_dc_leftovers "$_d" "$_f")
    echo "This will remove all containers, images, volumes and networks of $_d"
    if [ -n "$_left" ]; then
        echo "and delete these leftover files/folders:"
        printf '%s\n' "$_left" | sed 's/^/  /'
    fi
    printf 'Are you sure? [yes/N] '
    read _ans
    [ "$_ans" = "yes" ] || { echo "Aborted."; return 1; }
    _dc -f "$_f" down --rmi all --volumes --remove-orphans || return 1
    [ -n "$_left" ] || return 0
    printf '%s\n' "$_left" | while IFS= read -r _p; do
        # Docker-created bind-mount dirs are root-owned on Linux: fall back to sudo
        rm -rf "$_p" 2>/dev/null || sudo rm -rf "$_p"
        [ -e "$_p" ] && echo "dcde: could not remove $_p" >&2
    done
    echo "Removed leftover files."
}
# dcinfo [-v] [name]  — list containers (all or matching name wildcard)
#   without -v: one line per container: name, status, image, ports
#   with    -v: full docker inspect output for each matched container
dcinfo() {
    local _verbose=0 _name=""
    while [ $# -gt 0 ]; do
        case "$1" in
            -v) _verbose=1 ;;
            *)  _name="$1" ;;
        esac
        shift
    done
    local _filter=""
    [ -n "$_name" ] && _filter="--filter name=${_name}"
    if [ "$_verbose" = "1" ]; then
        docker ps -a $_filter --format '{{.Names}}' | while IFS= read -r _cname; do
            printf '=== %s ===\n' "$_cname"
            docker inspect "$_cname"
        done
    else
        docker ps -a $_filter --format 'table {{.Names}}\t{{.Status}}\t{{.Image}}\t{{.Ports}}'
    fi
}
# dclog [name] [nn]  — show docker logs for containers matching name (all if omitted)
#   nn: number of lines to show (default 10; 0 = entire log)
#   if first arg is an integer, it is treated as nn and all containers are shown
dclog() {
    local _name="" _lines="10"
    if [ $# -ge 1 ]; then
        case "$1" in
            ''|*[!0-9]*) _name="$1"; _lines="${2:-10}" ;;  # non-integer: it's the name
            *)            _lines="$1" ;;                    # integer: it's the line count
        esac
    fi
    local _containers
    if [ -n "$_name" ]; then
        _containers=$(docker ps -a --filter "name=${_name}" --format '{{.Names}}')
        if [ -z "$_containers" ]; then
            printf "dclog: no containers matching '%s'\n" "$_name" >&2; return 1
        fi
    else
        _containers=$(docker ps -a --format '{{.Names}}')
    fi
    printf '%s\n' "$_containers" | while IFS= read -r _cname; do
        printf '=== %s ===\n' "$_cname"
        if [ "$_lines" = "0" ]; then
            docker logs "$_cname" 2>&1
        else
            docker logs --tail "$_lines" "$_cname" 2>&1
        fi
    done
}

# _dr_pick [0|1]  — list containers and prompt for selection; 0=running only, 1=all (default)
_dr_pick() {
    local _all="${1:-1}"
    local _names
    if [ "$_all" = "1" ]; then
        _names=$(docker ps -a --format '{{.Names}}\t{{.Status}}\t{{.Image}}')
    else
        _names=$(docker ps --format '{{.Names}}\t{{.Status}}\t{{.Image}}')
    fi
    [ -z "$_names" ] && { printf 'dr: no containers found\n' >&2; return 1; }
    printf '%s\n' "$_names" | awk '{printf "  %2d)  %s\n", NR, $0}' >/dev/tty
    printf 'Pick [1]: ' >/dev/tty
    read _sel </dev/tty
    [ -z "$_sel" ] && { printf 'Cancelled.\n' >/dev/tty; return 1; }
    local _picked
    _picked=$(printf '%s\n' "$_names" | sed -n "${_sel}p" | cut -f1)
    [ -z "$_picked" ] && { printf 'dr: invalid selection\n' >&2; return 1; }
    printf '%s' "$_picked"
}
# dru  — docker start (attached): pick container to start in foreground
dru() {
    local _c
    _c=$(_dr_pick 1) || return 1
    docker start -a "$_c"
}
# drud  — docker start (detached): pick container to start in background
drud() {
    local _c
    _c=$(_dr_pick 1) || return 1
    docker start "$_c"
    printf 'Started: %s\n' "$_c"
}
# drd  — docker stop: pick running container to stop
drd() {
    local _c
    _c=$(_dr_pick 0) || return 1
    docker stop "$_c"
}
# drde  — docker stop + remove container, volumes, and image: pick container to erase
drde() {
    local _c _img _ans
    _c=$(_dr_pick 1) || return 1
    _img=$(docker inspect --format '{{.Config.Image}}' "$_c" 2>/dev/null)
    printf 'This will stop and remove container "%s" and its volumes. Are you sure? [yes/N] ' "$_c"
    read _ans
    [ "$_ans" = "yes" ] || { printf 'Aborted.\n'; return 1; }
    docker rm -f -v "$_c"
    if [ -n "$_img" ]; then
        printf 'Also remove image "%s"? [yes/N] ' "$_img"
        read _ans
        [ "$_ans" = "yes" ] && docker rmi "$_img"
    fi
}
# drinfo [-v] [name]  — list containers (all or matching name): same as dcinfo
drinfo() { dcinfo "$@"; }

_div_inspect() {
    local _name="$1"
    docker inspect "$_name" >/dev/null 2>&1 || {
        printf "div: container '%s' not found\n" "$_name" >&2; return 1
    }
    local _f _state _id _image _started _finished _restarts _proj _svc
    _f=$(docker inspect --format \
        '{{printf "%.12s" .Id}}|{{.Config.Image}}|{{.State.Status}}|{{.State.StartedAt}}|{{.State.FinishedAt}}|{{.RestartCount}}|{{index .Config.Labels "com.docker.compose.project"}}|{{index .Config.Labels "com.docker.compose.service"}}' \
        "$_name" 2>/dev/null)
    _id=$(       printf '%s' "$_f" | cut -d'|' -f1)
    _image=$(    printf '%s' "$_f" | cut -d'|' -f2)
    _state=$(    printf '%s' "$_f" | cut -d'|' -f3)
    _started=$(  printf '%s' "$_f" | cut -d'|' -f4)
    _finished=$( printf '%s' "$_f" | cut -d'|' -f5)
    _restarts=$( printf '%s' "$_f" | cut -d'|' -f6)
    _proj=$(     printf '%s' "$_f" | cut -d'|' -f7)
    _svc=$(      printf '%s' "$_f" | cut -d'|' -f8)
    printf '=== %s ===\n' "$_name"
    printf 'ID:        %s\n' "$_id"
    printf 'Image:     %s\n' "$_image"
    printf 'State:     %s\n' "$_state"
    printf 'Started:   %s\n' "$_started"
    [ "$_state" != "running" ] && printf 'Finished:  %s\n' "$_finished"
    printf 'Restarts:  %s\n' "$_restarts"
    if [ -n "$_proj" ]; then
        printf 'Compose:   project=%s  service=%s\n' "$_proj" "$_svc"
    else
        printf 'Type:      standalone\n'
    fi
    printf '\n--- Ports ---\n'
    docker inspect --format \
        '{{range $p,$b := .NetworkSettings.Ports}}{{if $b}}  {{$p}} -> {{(index $b 0).HostPort}}{{"\n"}}{{else}}  {{$p}} (not published){{"\n"}}{{end}}{{end}}' \
        "$_name" 2>/dev/null
    printf '\n--- Mounts ---\n'
    docker inspect --format \
        '{{range .Mounts}}  {{.Type}}: {{.Source}} -> {{.Destination}}{{if eq .RW false}} [ro]{{end}}{{"\n"}}{{end}}' \
        "$_name" 2>/dev/null
    printf '\n--- Networks ---\n'
    docker inspect --format \
        '{{range $n,$v := .NetworkSettings.Networks}}  {{$n}}: {{$v.IPAddress}}{{"\n"}}{{end}}' \
        "$_name" 2>/dev/null
    printf '\n--- Environment ---\n'
    docker inspect --format \
        '{{range .Config.Env}}  {{.}}{{"\n"}}{{end}}' \
        "$_name" 2>/dev/null
    if [ "$_state" = "running" ]; then
        printf '\n--- Resources ---\n'
        docker stats --no-stream --format \
            '  CPU: {{.CPUPerc}}   MEM: {{.MemUsage}}   NET: {{.NetIO}}   BLOCK: {{.BlockIO}}' \
            "$_name" 2>/dev/null
        printf '\n'
    fi
}
_div_list() {
    local _type="$1" _state="$2" _sort="${3:-name}" _rev="${4:-0}"
    local _all="-a" _xfilter=""
    case "$_state" in
        running) _all="" ;;
        stopped) _xfilter="--filter status=exited --filter status=created --filter status=dead" ;;
    esac
    local _names
    _names=$(docker ps $_all $_xfilter --format '{{.Names}}' 2>/dev/null)
    [ -z "$_names" ] && { printf "  (no containers found)\n"; return 1; }
    # Collect all data before any output to avoid blank-screen-while-loading
    local _inspect _stats _ps
    _inspect=$(printf '%s\n' "$_names" | xargs docker inspect \
        --format '{{slice .Name 1}}|{{index .Config.Labels "com.docker.compose.project"}}|{{.State.StartedAt}}|{{.State.Status}}' \
        2>/dev/null)
    _stats=$(docker stats --no-stream \
        --format '{{.Name}}|{{.CPUPerc}}|{{.MemUsage}}|{{.NetIO}}' 2>/dev/null)
    _ps=$(docker ps $_all $_xfilter \
        --format '{{.Names}}|{{.ID}}|{{.Status}}|{{.Image}}' 2>/dev/null)
    local _rows=""
    while IFS= read -r _name; do
        [ -z "$_name" ] && continue
        local _iline _proj _startedAt _cstate
        _iline=$(printf '%s\n' "$_inspect" | awk -F'|' -v n="$_name" '$1==n{print;exit}')
        _proj=$(     printf '%s' "$_iline" | cut -d'|' -f2)
        _startedAt=$(printf '%s' "$_iline" | cut -d'|' -f3)
        _cstate=$(   printf '%s' "$_iline" | cut -d'|' -f4)
        if [ -n "$_type" ]; then
            [ "$_type" = "compose" ] && [ -z "$_proj" ] && continue
            [ "$_type" = "single"  ] && [ -n "$_proj" ] && continue
        fi
        local _ttype="single"
        [ -n "$_proj" ] && _ttype="compose"
        local _psline _id _hstatus _image
        _psline=$(printf '%s\n' "$_ps" | awk -F'|' -v n="$_name" '$1==n{print;exit}')
        _id=$(     printf '%s' "$_psline" | cut -d'|' -f2)
        _hstatus=$(printf '%s' "$_psline" | cut -d'|' -f3)
        _image=$(  printf '%s' "$_psline" | cut -d'|' -f4)
        local _cpu="-" _mem="-" _net="-"
        if [ "$_cstate" = "running" ]; then
            local _sline
            _sline=$(printf '%s\n' "$_stats" | awk -F'|' -v n="$_name" '$1==n{print;exit}')
            if [ -n "$_sline" ]; then
                _cpu=$(printf '%s' "$_sline" | cut -d'|' -f2)
                _mem=$(printf '%s' "$_sline" | cut -d'|' -f3)
                _net=$(printf '%s' "$_sline" | cut -d'|' -f4)
            fi
        fi
        local _key
        case "$_sort" in
            id)     _key="$_id" ;;
            status) [ "$_cstate" = "running" ] && _key="A_${_name}" || _key="Z_${_name}" ;;
            uptime) [ "$_cstate" = "running" ] && _key="A_${_startedAt}" || _key="Z_${_startedAt}" ;;
            *)      _key="$_name" ;;
        esac
        _rows="${_rows}${_key}"$'\t'"${_name}"$'\t'"${_id}"$'\t'"${_ttype}"$'\t'"${_cstate}"$'\t'"${_hstatus}"$'\t'"${_cpu}"$'\t'"${_mem}"$'\t'"${_net}"$'\t'"${_image}"$'\n'
    done <<< "$_names"
    [ -z "$_rows" ] && { printf "  (no containers match filter)\n"; return 1; }
    local _sort_cmd="sort"
    [ "$_rev" = "1" ] && _sort_cmd="sort -r"
    printf "%-12s  %-20s  %-8s  %-8s  %-16s  %-6s  %-18s  %-14s  %s\n" \
        "ID" "NAME" "TYPE" "STATE" "STATUS" "CPU%" "MEM (used/limit)" "NET (in/out)" "IMAGE"
    printf '%s\n' "$(printf '%118s' '' | tr ' ' '-')"
    printf '%s' "$_rows" | eval "$_sort_cmd" | \
        while IFS=$'\t' read -r _k _name _id _ttype _cstate _hstatus _cpu _mem _net _image; do
            local _dstatus
            _dstatus=$(printf '%s' "$_hstatus" | sed 's/^Up /up /' | sed 's/^Exited ([0-9]*) /exit /')
            printf "%-12s  %-20s  %-8s  %-8s  %-16s  %-6s  %-18s  %-14s  %s\n" \
                "${_id:0:11}" "${_name:0:19}" "$_ttype" "$_cstate" "${_dstatus:0:15}" \
                "${_cpu:0:5}" "${_mem:0:17}" "${_net:0:13}" "${_image:0:28}"
        done
}
_div_tui_help() {
    printf '\n'
    printf '  %-34s  %s\n' 'FILTER TYPE' 'FILTER STATE'
    printf '  %-34s  %s\n' 's  single (docker run) only' 'r  running only'
    printf '  %-34s  %s\n' 'c  compose stacks only' 'x  stopped/exited only'
    printf '  %-34s  %s\n' 'a  all types (clear filter)' 'b  both states (clear filter)'
    printf '\n'
    printf '  %-34s  %s\n' 'SORT ORDER (same key = reverse)' 'ACTIONS'
    printf '  %-34s  %s\n' 'n  by name (default)' 'd  dig into container (full inspect)'
    printf '  %-34s  %s\n' 't  by status' 'l  show last 20 log lines'
    printf '  %-34s  %s\n' 'i  by container ID' 'm  manipulate: pick container, then'
    printf '  %-34s  %s\n' 'u  by uptime (running first)' '   start / stop / restart'
    printf '  %-34s  %s\n' '' '   (compose: acts on whole stack)'
    printf '  %-34s  %s\n' '' 'SPACE  force refresh now'
    printf '  %-34s  %s\n' '' 'q / ESC  quit'
    printf '  %-34s  %s\n' '' 'h / ?  toggle this help'
}
_div_picker_names() {
    # Returns sorted/filtered "name\tstatus\timage" lines matching current div state
    local _type="$1" _state="$2" _sort="${3:-name}" _rev="${4:-0}"
    local _all="-a" _xfilter=""
    case "$_state" in
        running) _all="" ;;
        stopped) _xfilter="--filter status=exited --filter status=created --filter status=dead" ;;
    esac
    local _ps _inspect=""
    _ps=$(docker ps $_all $_xfilter --format '{{.Names}}|{{.ID}}|{{.Status}}|{{.Image}}' 2>/dev/null)
    [ -z "$_ps" ] && return 1
    if [ "$_sort" = "uptime" ] || [ -n "$_type" ]; then
        _inspect=$(docker ps $_all $_xfilter --format '{{.Names}}' 2>/dev/null | \
            xargs docker inspect \
            --format '{{slice .Name 1}}|{{index .Config.Labels "com.docker.compose.project"}}|{{.State.StartedAt}}|{{.State.Status}}' \
            2>/dev/null)
    fi
    local _sort_cmd="sort"
    [ "$_rev" = "1" ] && _sort_cmd="sort -r"
    while IFS='|' read -r _name _id _hstatus _image; do
        [ -z "$_name" ] && continue
        local _key _proj="" _startedAt="" _cstate=""
        if [ -n "$_inspect" ]; then
            local _iline
            _iline=$(printf '%s\n' "$_inspect" | awk -F'|' -v n="$_name" '$1==n{print;exit}')
            _proj=$(     printf '%s' "$_iline" | cut -d'|' -f2)
            _startedAt=$(printf '%s' "$_iline" | cut -d'|' -f3)
            _cstate=$(   printf '%s' "$_iline" | cut -d'|' -f4)
        fi
        if [ -n "$_type" ]; then
            [ "$_type" = "compose" ] && [ -z "$_proj" ] && continue
            [ "$_type" = "single"  ] && [ -n "$_proj" ] && continue
        fi
        case "$_sort" in
            id)     _key="$_id" ;;
            status) printf '%s' "$_hstatus" | grep -q '^Up' && _key="A_${_name}" || _key="Z_${_name}" ;;
            uptime) [ "$_cstate" = "running" ] && _key="A_${_startedAt}" || _key="Z_${_startedAt}" ;;
            *)      _key="$_name" ;;
        esac
        printf '%s\t%s\t%s\t%s\n' "$_key" "$_name" "$_hstatus" "$_image"
    done <<< "$(printf '%s\n' "$_ps")" | eval "$_sort_cmd" | cut -f2-
}
_div_tui_pick() {
    # Shared picker: shows sorted list, returns selected name via stdout.
    # All display output goes to /dev/tty so it works inside $() substitution.
    local _prompt="$1" _type="$2" _state="$3" _sort="$4" _rev="$5"
    local _names _sel _picked _x
    _names=$(_div_picker_names "$_type" "$_state" "$_sort" "$_rev")
    if [ -z "$_names" ]; then
        printf 'No containers. Press any key...' >/dev/tty
        read -r _x </dev/tty; return 1
    fi
    printf '\033[2J\033[H' >/dev/tty
    printf '%s\n\n' "$_prompt" >/dev/tty
    printf '%s\n' "$_names" | awk -F'\t' '{printf "  %2d)  %-28s  %-22s  %s\n", NR, $1, $2, $3}' >/dev/tty
    printf '\nPick (q to cancel): ' >/dev/tty
    read -r _sel </dev/tty
    [ -z "$_sel" ] || [ "$_sel" = "q" ] && return 1
    _picked=$(printf '%s\n' "$_names" | sed -n "${_sel}p" | cut -f1)
    if [ -z "$_picked" ]; then printf 'Invalid.\n' >/dev/tty; sleep 1; return 1; fi
    printf '%s' "$_picked"
}
_div_tui_wait_key() {
    local _t _x
    printf '\n[Press any key to return to div]\n'
    _t=$(stty -g 2>/dev/null)
    stty cbreak -echo 2>/dev/null
    if [ -n "$ZSH_VERSION" ]; then read -t 60 -k 1 _x 2>/dev/null || true
    else read -t 60 -n 1 _x 2>/dev/null || true; fi
    stty "$_t" 2>/dev/null
}
_div_tui_dig() {
    local _type="$1" _state="$2" _sort="$3" _rev="$4" _picked
    _picked=$(_div_tui_pick "Select container (q to cancel):" "$_type" "$_state" "$_sort" "$_rev") || return
    clear
    _div_inspect "$_picked"
    _div_tui_wait_key
}
_div_tui_log() {
    local _type="$1" _state="$2" _sort="$3" _rev="$4" _picked
    _picked=$(_div_tui_pick "Select container for logs (q to cancel):" "$_type" "$_state" "$_sort" "$_rev") || return
    clear
    printf '=== logs: %s (last 20 lines) ===\n\n' "$_picked"
    docker logs --tail 20 "$_picked" 2>&1
    _div_tui_wait_key
}
_div_tui_manip() {
    local _type="$1" _state="$2" _sort="$3" _rev="$4"
    local _picked _action _proj _workdir _sel
    _picked=$(_div_tui_pick "Select container to manipulate (q to cancel):" "$_type" "$_state" "$_sort" "$_rev") || return
    # action picker
    printf '\033[2J\033[H' >/dev/tty
    printf 'Container: %s\n\n' "$_picked" >/dev/tty
    printf '  1)  start\n  2)  stop\n  3)  restart\n' >/dev/tty
    printf '\nAction (q to cancel): ' >/dev/tty
    read -r _sel </dev/tty
    case "$_sel" in
        1) _action=start ;;
        2) _action=stop ;;
        3) _action=restart ;;
        *) return ;;
    esac
    clear
    _proj=$(docker inspect --format '{{index .Config.Labels "com.docker.compose.project"}}' "$_picked" 2>/dev/null)
    if [ -n "$_proj" ]; then
        printf '=== %s compose stack: %s ===\n\n' "$_action" "$_proj"
        _workdir=$(docker inspect --format '{{index .Config.Labels "com.docker.compose.project.working_dir"}}' "$_picked" 2>/dev/null)
        if [ -n "$_workdir" ] && [ -d "$_workdir" ]; then
            docker compose -p "$_proj" --project-directory "$_workdir" "$_action" 2>&1
        else
            docker ps -a --filter "label=com.docker.compose.project=${_proj}" \
                --format '{{.Names}}' 2>/dev/null | xargs -r docker "$_action" 2>&1
        fi
    else
        printf '=== %s: %s ===\n\n' "$_action" "$_picked"
        docker "$_action" "$_picked" 2>&1
    fi
    _div_tui_wait_key
}
# div — docker TUI: live container view; q/ESC quit; s/c type; r/x state; n/t/i/u sort; d dig; l log; m manipulate (start/stop/restart); h help
div() {
    local _type="" _state="" _sort="name" _sort_rev=0 _help=0 _interval=5
    local _key _i _old_tty _sort_lbl _content
    while [ $# -gt 0 ]; do
        case "$1" in
            -s|--single)  _type=single ;;
            -c|--compose) _type=compose ;;
            -r|--running) _state=running ;;
            -x|--stopped) _state=stopped ;;
            --sort) shift; _sort="${1:-name}" ;;
            -*) printf "div: unknown option: %s\n" "$1" >&2; return 1 ;;
            *)  _div_inspect "$1"; return ;;
        esac
        shift
    done
    _old_tty=$(stty -g 2>/dev/null)
    stty cbreak -echo 2>/dev/null
    trap 'stty "$_old_tty" 2>/dev/null; trap - INT TERM; clear; return' INT TERM
    while true; do
        # Collect all data BEFORE clearing screen (one-sweep render, no blank-screen lag)
        _sort_lbl="${_sort}$([ "$_sort_rev" = "1" ] && printf 'v' || printf '^')"
        if [ "$_help" = "1" ]; then
            _content=$(_div_tui_help)
        else
            _content=$(_div_list "$_type" "$_state" "$_sort" "$_sort_rev" 2>&1)
        fi
        clear
        printf '[div] type:%-8s state:%-8s sort:%-10s| [s]sngl [c]comp [a]all  [r]run [x]stop [b]both\n' \
            "${_type:-both}" "${_state:-both}" "$_sort_lbl"
        printf '[n]name [t]status [i]id [u]uptime (same=rev)  [d]dig  [l]log(20)  [m]manipulate(start/stop/restart)  [SPC]refresh  [h/?]help  [q/ESC]quit\n'
        printf '%s\n' "$(printf '%118s' '' | tr ' ' '-')"
        printf '%s\n' "$_content"
        _i=0
        while [ "$_i" -lt "$((_interval * 10))" ]; do
            _key=""
            if [ -n "$ZSH_VERSION" ]; then
                read -t 0.1 -k 1 _key 2>/dev/null || true
            else
                read -t 0.1 -n 1 _key 2>/dev/null || true
            fi
            if [ -n "$_key" ]; then
                case "$_key" in
                    q|$'\e') stty "$_old_tty" 2>/dev/null; trap - INT TERM; clear; return ;;
                    h|'?')   _help=$(( 1 - _help )) ;;
                    s)  [ "$_type"  = "single"  ] && _type=""  || _type=single ;;
                    c)  [ "$_type"  = "compose" ] && _type=""  || _type=compose ;;
                    a)  _type="" ;;
                    r)  [ "$_state" = "running" ] && _state="" || _state=running ;;
                    x)  [ "$_state" = "stopped" ] && _state="" || _state=stopped ;;
                    b)  _state="" ;;
                    n)  [ "$_sort" = "name"   ] && _sort_rev=$(( 1 - _sort_rev )) || { _sort=name;   _sort_rev=0; } ;;
                    t)  [ "$_sort" = "status" ] && _sort_rev=$(( 1 - _sort_rev )) || { _sort=status; _sort_rev=0; } ;;
                    i)  [ "$_sort" = "id"     ] && _sort_rev=$(( 1 - _sort_rev )) || { _sort=id;     _sort_rev=0; } ;;
                    u)  [ "$_sort" = "uptime" ] && _sort_rev=$(( 1 - _sort_rev )) || { _sort=uptime; _sort_rev=0; } ;;
                    d)
                        stty "$_old_tty" 2>/dev/null
                        _div_tui_dig "$_type" "$_state" "$_sort" "$_sort_rev"
                        stty cbreak -echo 2>/dev/null
                        ;;
                    l)
                        stty "$_old_tty" 2>/dev/null
                        _div_tui_log "$_type" "$_state" "$_sort" "$_sort_rev"
                        stty cbreak -echo 2>/dev/null
                        ;;
                    m)
                        stty "$_old_tty" 2>/dev/null
                        _div_tui_manip "$_type" "$_state" "$_sort" "$_sort_rev"
                        stty cbreak -echo 2>/dev/null
                        ;;
                esac
                break
            fi
            _i=$((_i + 1))
        done
    done
    stty "$_old_tty" 2>/dev/null
    trap - INT TERM
    clear
}

# Open Visual Studio Code.
# Mac: simple wrapper for the 'code' CLI.
# Pi/Linux: SSH back to the connecting Mac and open VS Code with Remote SSH
#   pointing at this Pi. Requires Mac Remote Login enabled and Pi's key in
#   the Mac user's ~/.ssh/authorized_keys.
if [ "$_ALIAS_OS" = "darwin" ]; then
    alias vsc='code'
else
    vsc() {
        if [ -z "${SSH_CLIENT:-}" ]; then
            echo "vsc: not in an SSH session — use 'vscr <octet>' from your Mac" >&2; return 1
        fi
        local _mac _piip _path _qpath _mac_user
        _mac=$(printf '%s' "$SSH_CLIENT" | awk '{print $1}')
        _piip=$(hostname -I 2>/dev/null | awk '{print $1}')
        _path=$(realpath "${1:-$PWD}" 2>/dev/null || echo "${1:-$PWD}")
        _qpath=$(printf '%q' "$_path")
        # Mac username: use MAC_USER env var (set via raauth, or manually in ~/.bashrc)
        _mac_user="${MAC_USER:-}"
        local _target="${_mac_user:+${_mac_user}@}${_mac}"
        ssh -o BatchMode=yes -o ConnectTimeout=5 "$_target" \
            "PATH=\"\$PATH:/usr/local/bin:/opt/homebrew/bin\" code --remote ssh-remote+pi@${_piip} ${_qpath}" 2>/dev/null \
            || echo "vsc: could not reach Mac at $_target — ensure Remote Login is on and run 'raauth <octet>' from Mac to set MAC_USER on this Pi" >&2
    }
fi

# Clear screen
alias cls='clear'

# List all files/dirs in current directory created/modified today
# Optional arg: filter by name, case-insensitive. No *: exact match. With *: wildcard (quote if needed: dt '*.log').
# Unquoted wildcards that shell-expands to multiple names are handled automatically.
dt() {
  local today
  today="$(date +%Y-%m-%d)"
  if [[ $# -eq 0 ]]; then
    find . -maxdepth 1 -newermt "$today" ! -name "." | sort
  elif [[ $# -eq 1 ]]; then
    find . -maxdepth 1 -newermt "$today" ! -name "." -iname "$1" | sort
  else
    local find_args=( \( ) first=1 arg
    for arg in "$@"; do
      [[ $first -eq 0 ]] && find_args+=( -o )
      find_args+=( -iname "$arg" )
      first=0
    done
    find_args+=( \) )
    find . -maxdepth 1 -newermt "$today" ! -name "." "${find_args[@]}" | sort
  fi
}

# Show alias/function definitions. No arg = show all. Arg = case-insensitive wildcard match.
aalias() {
    if [[ -z "$1" ]]; then
        alias
        typeset -f
    else
        alias | grep -i "$1"
        { [ -n "$ZSH_VERSION" ] && print -l ${(k)functions} || declare -F | awk '{print $3}'; } \
            | grep -i "$1" | while IFS= read -r fn; do
            typeset -f "$fn"
        done
    fi
}

# List only directories in current directory, including hidden
# Optional arg: filter by name, case-insensitive. No *: exact match. With *: wildcard (quote if needed: dd 'ma*').
# Unquoted wildcards that shell-expands to multiple dirs are handled automatically.
dd() {
  if [[ $# -eq 0 ]]; then
    find . -maxdepth 1 -mindepth 1 -type d | sed 's|^\./||' | sort
  elif [[ $# -eq 1 ]]; then
    find . -maxdepth 1 -mindepth 1 -type d -iname "$1" | sed 's|^\./||' | sort
  else
    local find_args=( \( ) first=1 arg
    for arg in "$@"; do
      [[ $first -eq 0 ]] && find_args+=( -o )
      find_args+=( -iname "$arg" )
      first=0
    done
    find_args+=( \) )
    find . -maxdepth 1 -mindepth 1 -type d "${find_args[@]}" | sed 's|^\./||' | sort
  fi
}

# Display folder/file tree rooted at current (or given) directory, like Windows tree
# Pure shell — no external commands (no find, sort, basename, uname)
# Return file size in bytes (cross-platform)
_tree_filesize() {
    if [ "$_ALIAS_OS" = "darwin" ]; then
        stat -f%z "$1" 2>/dev/null || echo 0
    else
        stat -c%s "$1" 2>/dev/null || echo 0
    fi
}
# Format bytes as human-readable string (e.g. 4.2M)
_tree_humansize() {
    local b="$1"
    if [ "$b" -ge 1073741824 ]; then awk "BEGIN{printf \"%.1fG\", $b/1073741824}"
    elif [ "$b" -ge 1048576 ];   then awk "BEGIN{printf \"%.1fM\", $b/1048576}"
    elif [ "$b" -ge 1024 ];      then awk "BEGIN{printf \"%.1fK\", $b/1024}"
    else echo "${b}B"; fi
}
_tree_helper() {
    local dir="$1" prefix="$2" show_usage="${3:-0}" hidden="${4:-0}"
    local entries=() entry i=0 count
    if [ -n "$ZSH_VERSION" ]; then
        if [ "$hidden" = "1" ]; then
            eval 'for entry in "$dir"/*(ND); do entries+=("$entry"); done'
        else
            eval 'for entry in "$dir"/*(N); do entries+=("$entry"); done'
        fi
    else
        local _ng; _ng=$(shopt -p nullglob 2>/dev/null)
        shopt -s nullglob 2>/dev/null
        if [ "$hidden" = "1" ]; then
            local _dg; _dg=$(shopt -p dotglob 2>/dev/null)
            shopt -s dotglob 2>/dev/null
            for entry in "$dir"/*; do entries+=("$entry"); done
            eval "$_dg" 2>/dev/null
        else
            for entry in "$dir"/*; do entries+=("$entry"); done
        fi
        eval "$_ng" 2>/dev/null
    fi
    count=${#entries[@]}
    for entry in "${entries[@]}"; do
        i=$((i+1))
        local name="${entry##*/}"
        local size_tag=""
        if [ "$show_usage" = "1" ]; then
            if [ -d "$entry" ]; then
                local sz; sz=$(du -sk "$entry" 2>/dev/null | awk '{printf "%.0f\n", $1*1024}')
                size_tag="[$(_tree_humansize "${sz:-0}")] "
            else
                size_tag="[$(_tree_humansize "$(_tree_filesize "$entry")")] "
            fi
        fi
        if [ "$i" -eq "$count" ]; then
            echo "${prefix}└── ${size_tag}${name}"
            [ -d "$entry" ] && _tree_helper "$entry" "${prefix}    " "$show_usage" "$hidden"
        else
            echo "${prefix}├── ${size_tag}${name}"
            [ -d "$entry" ] && _tree_helper "$entry" "${prefix}│   " "$show_usage" "$hidden"
        fi
    done
}
# Display folder/file tree; -u sizes on each node; -h hidden files; -t top-level dirs with total recursive size; -z with -t sorts by size ascending (largest last)
tree() {
    local dir="." show_usage=0 hidden=0 show_totals=0 sort_size=0
    for arg in "$@"; do
        case "$arg" in
            -*) case "$arg" in *u*) show_usage=1 ;; esac
                case "$arg" in *h*) hidden=1 ;; esac
                case "$arg" in *t*) show_totals=1 ;; esac
                case "$arg" in *z*) sort_size=1 ;; esac ;;
            *)  dir="$arg" ;;
        esac
    done
    if [ "$show_totals" = "1" ]; then
        local entries=() entry i=0 count
        if [ -n "$ZSH_VERSION" ]; then
            if [ "$hidden" = "1" ]; then
                eval 'for entry in "$dir"/*(ND/); do entries+=("$entry"); done'
            else
                eval 'for entry in "$dir"/*(N/); do entries+=("$entry"); done'
            fi
        else
            local _ng; _ng=$(shopt -p nullglob 2>/dev/null)
            shopt -s nullglob 2>/dev/null
            if [ "$hidden" = "1" ]; then
                local _dg; _dg=$(shopt -p dotglob 2>/dev/null)
                shopt -s dotglob 2>/dev/null
                for entry in "$dir"/*/; do entries+=("${entry%/}"); done
                eval "$_dg" 2>/dev/null
            else
                for entry in "$dir"/*/; do entries+=("${entry%/}"); done
            fi
            eval "$_ng" 2>/dev/null
        fi
        local size_pairs=() _tname _tsz pair
        for entry in "${entries[@]}"; do
            _tsz=$(du -sk "$entry" 2>/dev/null | awk '{printf "%.0f\n", $1*1024}')
            size_pairs+=("${_tsz:-0}	${entry}")
        done
        if [ "$sort_size" = "1" ]; then
            local sorted=()
            while IFS= read -r pair; do sorted+=("$pair"); done \
                < <(printf '%s\n' "${size_pairs[@]}" | sort -t$'\t' -k1 -n)
            size_pairs=("${sorted[@]}")
        fi
        echo "$dir"
        count=${#size_pairs[@]}
        i=0
        for pair in "${size_pairs[@]}"; do
            i=$((i+1))
            _tsz="${pair%%	*}"
            _tname="${pair##*	}"
            _tname="${_tname##*/}"
            if [ "$i" -eq "$count" ]; then
                echo "└── [$(_tree_humansize "${_tsz:-0}")] ${_tname}"
            else
                echo "├── [$(_tree_humansize "${_tsz:-0}")] ${_tname}"
            fi
        done
        return
    fi
    if [ "$show_usage" = "1" ]; then
        local total; total=$(du -sk "$dir" 2>/dev/null | awk '{printf "%.0f\n", $1*1024}')
        echo "$dir  [$(_tree_humansize "${total:-0}")]"
    else
        echo "$dir"
    fi
    _tree_helper "$dir" "" "$show_usage" "$hidden"
}

# Like tree but directories only; -j/--jumplocations adds all dirs to ~/.jumplocations
_treed_in_jump() {
    local entry="$1" cache="$HOME/.jumplocations" line
    [ -f "$cache" ] || return 1
    while IFS= read -r line; do [ "$line" = "$entry" ] && return 0; done < "$cache"
    return 1
}
_treed_helper() {
    local dir="$1" prefix="$2" jump="${3:-0}" hidden="${4:-0}"
    local entries=() entry i=0 count
    if [ -n "$ZSH_VERSION" ]; then
        if [ "$hidden" = "1" ]; then
            eval 'for entry in "$dir"/*(ND/); do entries+=("$entry"); done'
        else
            eval 'for entry in "$dir"/*(N/); do entries+=("$entry"); done'
        fi
    else
        local _ng; _ng=$(shopt -p nullglob 2>/dev/null)
        shopt -s nullglob 2>/dev/null
        if [ "$hidden" = "1" ]; then
            local _dg; _dg=$(shopt -p dotglob 2>/dev/null)
            shopt -s dotglob 2>/dev/null
            for entry in "$dir"/*; do [ -d "$entry" ] && entries+=("$entry"); done
            eval "$_dg" 2>/dev/null
        else
            for entry in "$dir"/*; do [ -d "$entry" ] && entries+=("$entry"); done
        fi
        eval "$_ng" 2>/dev/null
    fi
    count=${#entries[@]}
    for entry in "${entries[@]}"; do
        i=$((i+1))
        local name="${entry##*/}"
        [ "$jump" = "1" ] && { _treed_in_jump "$entry" || echo "$entry" >> "$HOME/.jumplocations"; }
        if [ "$i" -eq "$count" ]; then
            echo "${prefix}└── $name"
            _treed_helper "$entry" "${prefix}    " "$jump" "$hidden"
        else
            echo "${prefix}├── $name"
            _treed_helper "$entry" "${prefix}│   " "$jump" "$hidden"
        fi
    done
}
treed() {
    local dir="." jump=0 hidden=0
    for arg in "$@"; do
        case "$arg" in
            --jumplocations) jump=1 ;;
            -*) case "$arg" in *j*) jump=1 ;; esac
                case "$arg" in *h*) hidden=1 ;; esac ;;
            *) dir="$arg" ;;
        esac
    done
    # Resolve to absolute path so jump entries are always absolute
    local abs_dir
    case "$dir" in
        /*) abs_dir="$dir" ;;
        .)  abs_dir="$PWD" ;;
        *)  abs_dir="$PWD/$dir" ;;
    esac
    [ "$jump" = "1" ] && { _treed_in_jump "$abs_dir" || echo "$abs_dir" >> "$HOME/.jumplocations"; }
    echo "$abs_dir"
    _treed_helper "$abs_dir" "" "$jump" "$hidden"
    [ "$jump" = "1" ] && echo "Directories added to ~/.jumplocations"
}

# Show free disk space on the filesystem containing the current directory
fr() { df -h "$PWD" | awk 'NR==2 {printf "Free: %s  Used: %s  Total: %s  (%s used)\n", $4, $3, $2, $5}'; }

# Find file recursively from current directory (ff <partial name> [dir])
ff()  { find "${2:-.}" -not -path "*/.*" -iname "*$1*" 2>/dev/null; }   # skips hidden files/dirs
fff() { find "${2:-.}" -iname "*$1*" 2>/dev/null; }                      # includes hidden (dot) files/dirs

# Show fingerprints of all keys in ~/.ssh (private + public, to verify they match)
sshfp() {
    for pub in ~/.ssh/id_*.pub; do
        pri="${pub%.pub}"
        echo "--- $(basename $pri) ---"
        [[ -f "$pri" ]] && echo "  private: $(ssh-keygen -lf "$pri" 2>/dev/null | awk '{print $1, $2}')" || echo "  private: not found"
        echo "  public:  $(ssh-keygen -lf "$pub" | awk '{print $1, $2}')"
    done
}


# Open file/folder/URL in default app (equivalent of Windows start/ShellExecute)
alias w='open'
[ -n "$BASH_VERSION" ] && complete -o default -o filenames w

# System dashboard — run on Raspberry Pi after SSH'ing in
# Usage: cpu [-b|--brief]  (default)   compact one-screen summary
#        cpu [-v|--verbose]            full section-by-section view
cpu() {
    local _mode=brief
    case "${1:-}" in
        -v|--verbose) _mode=verbose ;;
        -b|--brief|'') _mode=brief ;;
        *) echo "Usage: cpu [-b|--brief] [-v|--verbose]" >&2; return 1 ;;
    esac

    local _model _cores _os _docker
    _model=$(grep -m1 "Model" /proc/cpuinfo 2>/dev/null | sed 's/.*: //' || \
             grep -m1 "model name" /proc/cpuinfo 2>/dev/null | sed 's/.*: //' || echo "(unknown)")
    _cores=$(nproc 2>/dev/null || grep -c '^processor' /proc/cpuinfo 2>/dev/null || echo '?')
    _os=$(grep PRETTY_NAME /etc/os-release 2>/dev/null | cut -d'"' -f2 || echo "(unknown)")
    _docker=$(docker --version 2>/dev/null | sed 's/Docker version \(.*\),.*/\1/' || echo "(not installed)")

    if [ "$_mode" = "brief" ]; then
        local _mem _swap _disk _since
        _mem=$(free -m 2>/dev/null | awk '/^Mem:/ {printf "%dM / %dM", $3, $2}')
        _swap=$(free -m 2>/dev/null | awk '/^Swap:/{printf "%dM / %dM", $3, $2}')
        _disk=$(df -h / 2>/dev/null | awk 'NR==2{printf "%s / %s (%s)", $3, $2, $5}')
        _since=$(uptime -s 2>/dev/null || who -b 2>/dev/null | awk '{print $3,$4}' || uptime)
        printf "CPU:    %s (%s cores)\n" "$_model" "$_cores"
        printf "OS:     %s\n" "$_os"
        printf "Mem:    %s   swap: %s\n" "$_mem" "$_swap"
        printf "Disk:   %s [/]\n" "$_disk"
        ip -brief addr 2>/dev/null | grep -v '^lo\|^veth\|^br-\|^docker' | \
            awk 'NR==1{printf "Net:    %s\n",$0} NR>1{printf "        %s\n",$0}' || \
            echo "Net:    (unavailable)"
        printf "Docker: %s\n" "$_docker"
        printf "Since:  %s\n" "$_since"
        echo "(use cpu -v for full details)"
    else
        echo "=== CPU ==="
        echo "$_model"
        echo "Cores: $_cores"
        echo ""
        echo "=== OS ==="
        echo "$_os"
        echo ""
        echo "=== Memory ==="
        free -h 2>/dev/null || echo "(free not available)"
        echo ""
        echo "=== Storage ==="
        df -h 2>/dev/null || echo "(df not available)"
        echo ""
        echo "=== Network ==="
        ip -brief addr 2>/dev/null || ip addr 2>/dev/null || echo "(ip not available)"
        echo ""
        echo "=== Docker ==="
        echo "$_docker"
        echo ""
        echo "=== Last Reboot ==="
        uptime -s 2>/dev/null || who -b 2>/dev/null || uptime
    fi
}

# Run htop; auto-install via apt-get on Linux if missing (never installs on macOS)
htop() {
    if ! command -v htop >/dev/null 2>&1; then
        if [ "$_ALIAS_OS" = "darwin" ]; then
            echo "htop is not installed. Install it manually (e.g. brew install htop)." >&2
            return 1
        else
            echo "htop not found -- installing via apt-get..." >&2
            sudo apt-get install -y -qq htop
        fi
    fi
    command htop "$@"
}

# Count all files in current directory tree, grouped by extension; optional start dir
# Output: extension (left-aligned) + count (right-aligned), sorted by count desc
psfe() {
    find "${1:-.}" -type f | awk -F/ '{n=$NF; d=index(n,"."); if(d>1){e=substr(n,d)}else{e="(none)"}; c[e]++} END{for(e in c) print c[e],e}' | sort -rn | awk '{printf "%-16s %5d\n", $2, $1}'
}

# Find empty directories; -d: delete leaves; -dr: delete recursively until none remain; optional start dir
psfed() {
    local dir="." flag=""
    for arg in "$@"; do
        case "$arg" in
            -d|-dr) flag="$arg" ;;
            *) dir="$arg" ;;
        esac
    done
    case "$flag" in
        -dr)
            local result
            while result=$(find "$dir" -mindepth 1 -depth -type d -empty 2>/dev/null) && [ -n "$result" ]; do
                echo "$result"
                find "$dir" -mindepth 1 -depth -type d -empty -delete 2>/dev/null
            done
            ;;
        -d)
            find "$dir" -mindepth 1 -depth -type d -empty -delete 2>/dev/null
            ;;
        "")
            find "$dir" -mindepth 1 -type d -empty 2>/dev/null
            ;;
        *)
            echo "Usage: psfed [-d|-dr] [dir]" >&2
            return 1
            ;;
    esac
}

# Pull latest alias repo (shallow, strips old history) and re-run deploy.sh
alu() {
    local dir="${DOTFILES:-$HOME/alias}"
    git -C "$dir" fetch --depth=1 origin master || return 1
    local _ahead
    if [ ! -f "$dir/.git/shallow" ]; then
        _ahead=$(git -C "$dir" log origin/master..HEAD --oneline 2>/dev/null)
        if [[ -n "$_ahead" ]]; then
            echo "alu: WARNING — these local commits will be lost:"
            echo "$_ahead" | sed 's/^/  /'
            printf "Continue? [y/N] "
            read -r _r
            [[ "${_r:0:1}" == [yY] ]] || { echo "Aborted."; return 1; }
        fi
    fi
    git -C "$dir" reset --hard origin/master &&
    git -C "$dir" gc --prune=all --quiet &&
    bash "$dir/deploy.sh"
}

# Show Mac-to-Mac alias reference
mch() {
    echo "Mac aliases  (user: rainers, key: ~/.ssh/id_rsa, host: <name>.local)"
    echo "  mcp <name>               — SSH              (e.g. mcp mm)"
    echo "  mcw <name>               — SFTP             (e.g. mcw mb)"
    echo "  mcc <name[,name]> <cmd>  — run command      (e.g. mcc mm,mb uptime)"
    echo "  mcv <name>               — Screen Sharing   (e.g. mcv mm)"
}

# Open Screen Sharing (VNC) to <name>.local (e.g. mcv mm)
mcv() { open "vnc://${1}.local"; }

# Connect via SSH to rainers@<name>.local using private key (e.g. mcp mm)
mcp() { ssh -i ~/.ssh/id_rsa "rainers@${1}.local"; }

# Connect via SFTP to rainers@<name>.local using private key (e.g. mcw mm)
mcw() { sftp -i ~/.ssh/id_rsa "rainers@${1}.local"; }

# Run a command on one or more Macs by .local name (comma-separated) (e.g. mcc mm ls -la)
mcc() {
    local _cmd; _cmd=$(printf 'shopt -s expand_aliases; %s' "${@:2}")
    case "$1" in
        *,*)
            local h
            for h in $(printf '%s' "$1" | tr ',' ' '); do
                printf '\n-- %s --\n' "$h"
                printf '%s\n' "$_cmd" | ssh -i ~/.ssh/id_rsa "rainers@${h}.local" bash -i 2>/dev/null
            done
            ;;
        *)
            printf '%s\n' "$_cmd" | ssh -i ~/.ssh/id_rsa "rainers@${1}.local" bash -i 2>/dev/null
            ;;
    esac
}

# Disk speed test (read/write benchmark on current directory)
alias dst='~/deb/disk_speed_test'

# Open deb interactive menu (~/deb/menu); optional choice arg (e.g. db b); skipped if not installed
db() { [ -x "$HOME/deb/menu" ] && "$HOME/deb/menu" "$@" || echo "db: ~/deb/menu not found or not executable" >&2; }

# Terminal ping monitor (pinginfoview); auto-detects site from local DNS
piv() {
    if [ ! -x "$HOME/deb/pinginfoview" ]; then
        echo "piv: deb repo not installed. Install with:" >&2
        echo "  bash <(curl -fsSL https://raw.githubusercontent.com/refap3/deb/master/install.sh)" >&2
        return 1
    fi
    if [ -n "$1" ]; then
        "$HOME/deb/pinginfoview" "$1"
    else
        # Query each site's nameserver directly — fallback chain: dig → nslookup → /dev/tcp
        _site_resolves() {
            local ns="$1" domain="$2"
            if command -v dig >/dev/null 2>&1; then
                dig "@$ns" "$domain" +short +time=1 +tries=1 2>/dev/null | grep -v '^;' | grep -q .
            elif command -v nslookup >/dev/null 2>&1; then
                nslookup "$domain" "$ns" 2>/dev/null | grep -q "^Name:"
            else
                (echo >/dev/tcp/"$ns"/53) 2>/dev/null
            fi
        }
        local hosts_file
        if _site_resolves 192.168.1.203 ssb8.local; then
            hosts_file="$HOME/deb/hosts-vienna.txt"
        elif _site_resolves 192.168.1.198 pi.hole; then
            hosts_file="$HOME/deb/hosts-aigen.txt"
        else
            hosts_file="$HOME/deb/hosts.txt"
        fi
        unset -f _site_resolves
        "$HOME/deb/pinginfoview" "$hosts_file"
    fi
}

# Interactive network troubleshooting menu (ipconfig/arp/dns/ping/bw)
alias nw='~/alias/nwtools'

# Strip OceanofPDF branding from EPUB files (soc <file.epub> [-o out] [--dry-run] [--no-backup] [--keep-pages])
alias soc='python3 ~/alias/stripocean.py'

# Translate or condense an EPUB (epubtrans <book.epub> [-l de] [--summarize light|medium|deep|0.45] [--digest] [-m claude-opus-5] [--dry-run] [--sample N]; output name is automatic)
alias epubtrans='PYTHONPATH="$HOME/epubtrans${PYTHONPATH:+:$PYTHONPATH}" python3 -m epubtrans.cli'

# Pull latest deb repo (shallow, strips old history)
dbu() {
    local dir="${DEB_DIR:-$HOME/deb}"
    git -C "$dir" fetch --depth=1 origin master || return 1
    local _ahead
    # Skip check on shallow clones — grafted history causes false diverge
    if [ ! -f "$dir/.git/shallow" ]; then
        _ahead=$(git -C "$dir" log origin/master..HEAD --oneline 2>/dev/null)
        if [[ -n "$_ahead" ]]; then
            echo "dbu: WARNING — these local commits will be lost:"
            echo "$_ahead" | sed 's/^/  /'
            printf "Continue? [y/N] "
            read -r _r
            [[ "${_r:0:1}" == [yY] ]] || { echo "Aborted."; return 1; }
        fi
    fi
    git -C "$dir" reset --hard origin/master &&
    git -C "$dir" gc --prune=all --quiet
}

# Update all repos (alias, deb, dockersource, macscp, mdedit, marcujump, claudeCode) and run install steps [-full|-shallow]
superupdate() {
    local _pass=0 _skip=0 _fail=0 _mode=""

    for _a in "$@"; do
        case "$_a" in
            -full)    _mode=full   ;;
            -shallow) _mode=shallow ;;
        esac
    done

    # Plain git-only update helper
    _sup() {
        local _n="$1" _d="$2" _cmd="$3"
        if [ ! -d "$_d/.git" ]; then
            printf '  %-14s skipped\n' "$_n"; _skip=$((_skip+1)); return 0
        fi
        printf '\n--- %s\n' "$_n"
        if eval "$_cmd"; then _pass=$((_pass+1))
        else printf '%s: FAILED\n' "$_n" >&2; _fail=$((_fail+1)); fi
    }

    # Python repo update: git pull, then pip only if requirements.txt changed
    # $3 = mode (full|shallow|"")
    _sup_py() {
        local _n="$1" _d="$2" _m="${3:-}"
        if [ ! -d "$_d/.git" ]; then
            printf '  %-14s skipped\n' "$_n"; _skip=$((_skip+1)); return 0
        fi
        printf '\n--- %s\n' "$_n"
        local _req="$_d/requirements.txt" _h0="" _h1="" _pulled=0
        [ -f "$_req" ] && _h0=$(cksum "$_req" 2>/dev/null)
        if [ "$_m" = full ]; then
            git -C "$_d" fetch --unshallow origin 2>/dev/null || true
            git -C "$_d" pull && _pulled=1
        elif [ "$_m" = shallow ]; then
            git -C "$_d" fetch --depth=1 origin \
                && git -C "$_d" reset --hard FETCH_HEAD && _pulled=1
        else
            git -C "$_d" pull && _pulled=1
        fi
        if [ "$_pulled" = 1 ]; then
            [ -f "$_req" ] && _h1=$(cksum "$_req" 2>/dev/null)
            if [ "$_h0" != "$_h1" ] || [ -z "$_h0" ]; then
                printf 'requirements changed -- updating pip deps\n'
                "$_d/.venv/bin/pip" install -q --upgrade pip
                "$_d/.venv/bin/pip" install -q -r "$_req"
            else
                printf 'requirements unchanged -- pip skipped\n'
            fi
            _pass=$((_pass+1))
        else
            printf '%s: FAILED\n' "$_n" >&2; _fail=$((_fail+1))
        fi
    }

    local _label=""
    [ -n "$_mode" ] && _label=" ($_mode)"
    printf 'superupdate%s -- updating installed repos ...\n' "$_label"

    local _al="${DOTFILES:-$HOME/alias}"
    local _db="${DEB_DIR:-$HOME/deb}"
    local _ds="$HOME/dockersource"
    local _ms="${MACSCP_DIR:-$HOME/macscp}"
    local _md="${MDEDIT_DIR:-$HOME/mdedit}"
    local _mj="$HOME/marcujump"
    local _cc="$HOME/claudeExperiments"

    if [ "$_mode" = full ]; then
        _sup  alias        "$_al" "git -C '$_al' fetch --unshallow origin master 2>/dev/null || git -C '$_al' fetch origin master; git -C '$_al' reset --hard origin/master && bash '$_al/deploy.sh'"
        _sup  deb          "$_db" "git -C '$_db' fetch --unshallow origin master 2>/dev/null || git -C '$_db' fetch origin master; git -C '$_db' reset --hard origin/master"
        _sup  dockersource "$_ds" "{ git -C '$_ds' fetch --unshallow origin 2>/dev/null || true; } && git -C '$_ds' pull --ff-only"
        _sup  marcujump    "$_mj" "{ git -C '$_mj' fetch --unshallow origin 2>/dev/null || true; } && git -C '$_mj' pull --ff-only"
        _sup  claudeCode   "$_cc" "{ git -C '$_cc' fetch --unshallow origin 2>/dev/null || true; } && git -C '$_cc' pull --ff-only"
    elif [ "$_mode" = shallow ]; then
        _sup  alias        "$_al" "git -C '$_al' fetch --depth=1 origin master && git -C '$_al' reset --hard origin/master && git -C '$_al' gc --prune=all --quiet && bash '$_al/deploy.sh'"
        _sup  deb          "$_db" "git -C '$_db' fetch --depth=1 origin master && git -C '$_db' reset --hard origin/master && git -C '$_db' gc --prune=all --quiet"
        _sup  dockersource "$_ds" "git -C '$_ds' fetch --depth=1 origin && git -C '$_ds' reset --hard FETCH_HEAD"
        _sup  marcujump    "$_mj" "git -C '$_mj' fetch --depth=1 origin && git -C '$_mj' reset --hard FETCH_HEAD"
        _sup  claudeCode   "$_cc" "git -C '$_cc' fetch --depth=1 origin && git -C '$_cc' reset --hard FETCH_HEAD"
    else
        _sup  alias        "$_al" "git -C '$_al' fetch --depth=1 origin master && git -C '$_al' reset --hard origin/master && git -C '$_al' gc --prune=all --quiet && bash '$_al/deploy.sh'"
        _sup  deb          "$_db" "git -C '$_db' fetch --depth=1 origin master && git -C '$_db' reset --hard origin/master && git -C '$_db' gc --prune=all --quiet"
        _sup  dockersource "$_ds" "git -C '$_ds' pull --ff-only"
        _sup  marcujump    "$_mj" "git -C '$_mj' pull --ff-only"
        _sup  claudeCode   "$_cc" "git -C '$_cc' pull --ff-only"
    fi
    _sup_py macscp "$_ms" "$_mode"
    _sup_py mdedit "$_md" "$_mode"

    unset -f _sup _sup_py 2>/dev/null || true
    printf '\nsuperupdate: updated %d  skipped %d  failed %d\n' "$_pass" "$_skip" "$_fail"
    [ "$_fail" -eq 0 ]
}

# --- shared repo table and helpers for superinstall / superwipe -------------
# Underscore-prefixed so alh does not list them.

# name|dir|clone url|installer url ("-" = plain clone)|platform (any|linux|mac)|extra paths removed on wipe
_sr_table() {
    cat <<'EOF'
alias|~/alias|https://github.com/refap3/alias|https://raw.githubusercontent.com/refap3/alias/master/install.sh|any|~/.zshrc ~/.bashrc ~/.gitalias.zsh ~/.jump.sh ~/.ssh/config
deb|~/deb|https://github.com/refap3/deb|https://raw.githubusercontent.com/refap3/deb/master/install.sh|linux|
dockersource|~/dockersource|https://github.com/refap3/dockersource|-|any|
macscp|~/macscp|https://github.com/refap3/macscp|https://raw.githubusercontent.com/refap3/macscp/main/install.sh|mac|~/.local/bin/macscp ~/.local/bin/macscp-update
mdedit|~/mdedit|https://github.com/refap3/mdedit|https://raw.githubusercontent.com/refap3/mdedit/main/install.sh|any|~/.local/bin/mdedit ~/.local/bin/mdedit-update
marcujump|~/marcujump|https://github.com/refap3/marcujump|-|any|
claudeCode|~/claudeExperiments|https://github.com/refap3/claudeCode|-|any|
epubtrans|~/epubtrans|https://github.com/refap3/epubtrans|-|any|
EOF
}

# ~ -> $HOME for every word of a path list; prints one path per line
# (no unquoted-$var iteration -- zsh does not word-split those)
_sr_paths() {
    local _p
    printf '%s\n' "$1" | tr ' ' '\n' | while IFS= read -r _p; do
        [ -n "$_p" ] && printf '%s\n' "${_p/#\~/$HOME}"
    done
}

# Look up one table row by repo name
_sr_row() {
    local _r
    while IFS= read -r _r; do
        case "$_r" in "$1|"*) printf '%s' "$_r"; return 0 ;; esac
    done <<EOF
$(_sr_table)
EOF
    return 1
}

# Run an installer script with a real stdin when one is available
# (installers such as deb's prompt, and the caller may itself be fed from a pipe)
_sr_run() {
    # -r is not enough: /dev/tty exists but is not openable in a detached session
    if { : < /dev/tty; } 2>/dev/null; then bash "$1" < /dev/tty; else bash "$1"; fi
}

# mac|linux for the current node
_sr_os() {
    if [ "$(uname -s)" = Darwin ]; then printf 'mac'; else printf 'linux'; fi
}

# Print the numbered repo menu, read a selection, put the chosen names in $_SR_PICKED
# $1 = verb shown in the header (install|wipe)
_sr_pick() {
    local _verb="$1" _os _n=0 _name _dir _url _inst _plat _extra _mark _note
    _os=$(_sr_os)
    _SR_PICKED=""

    printf '\nsuper%s -- known repos on this node (%s)\n\n' "$_verb" "$_os"
    while IFS='|' read -r _name _dir _url _inst _plat _extra; do
        [ -n "$_name" ] || continue
        _n=$((_n+1))
        _dir=$(_sr_paths "$_dir")
        _mark="   -   "; [ -d "$_dir/.git" ] && _mark=" [inst]"
        _note=""
        [ "$_plat" != any ] && [ "$_plat" != "$_os" ] && _note="  ($_plat only)"
        printf '  %d) %-14s %s  %s%s\n' "$_n" "$_name" "$_mark" "$_dir" "$_note"
    done <<EOF
$(_sr_table)
EOF

    printf '\nSelect repos to %s (e.g. 1 3 5, or "all"), empty to cancel: ' "$_verb"
    local _sel; read -r _sel
    _sel=$(printf '%s' "$_sel" | tr ',' ' ')
    [ -n "$_sel" ] || { printf 'Cancelled.\n'; return 1; }

    local _picked="" _rest="$_sel" _tok _i
    case "$_sel" in
        all|a|ALL|A) _picked=$(_sr_table | cut -d'|' -f1) ;;
        *)
            while [ -n "$_rest" ]; do
                _tok="${_rest%% *}"
                case "$_rest" in *' '*) _rest="${_rest#* }" ;; *) _rest="" ;; esac
                [ -n "$_tok" ] || continue
                case "$_tok" in
                    ''|*[!0-9]*) printf 'ignoring "%s" -- not a number\n' "$_tok" >&2; continue ;;
                esac
                _i=0
                while IFS='|' read -r _name _dir _url _inst _plat _extra; do
                    [ -n "$_name" ] || continue
                    _i=$((_i+1))
                    [ "$_i" = "$_tok" ] && _picked="$_picked$_name
"
                done <<EOF
$(_sr_table)
EOF
            done ;;
    esac
    _SR_PICKED=$(printf '%s' "$_picked" | sed '/^$/d')
    [ -n "$_SR_PICKED" ] || { printf 'Nothing selected.\n'; return 1; }

    printf '\nSelected: %s\n' "$(printf '%s' "$_SR_PICKED" | tr '\n' ' ')"
}

# Set a freshly installed repo to full or depth=1 history
_sr_depth() {
    local _d="$1" _m="$2"
    [ -d "$_d/.git" ] || return 0
    case "$_m" in
        full)
            git -C "$_d" fetch --unshallow origin 2>/dev/null || true ;;
        shallow)
            if [ ! -f "$_d/.git/shallow" ]; then
                git -C "$_d" fetch --depth=1 origin 2>/dev/null \
                    && git -C "$_d" reset --hard FETCH_HEAD >/dev/null 2>&1 \
                    && git -C "$_d" gc --prune=all --quiet
            fi ;;
    esac
    return 0
}

# Install local repos (alias, deb, dockersource, macscp, mdedit, marcujump, claudeCode, epubtrans) — interactive picker [-full|-shallow]
superinstall() {
    local _mode=""
    for _a in "$@"; do
        case "$_a" in
            -full)    _mode=full ;;
            -shallow) _mode=shallow ;;
            -h|--help)
                printf 'Usage: superinstall [-full|-shallow]\n'
                printf '  lists all known repos, marks the installed ones, installs your picks\n'
                printf '  -full     keep full git history\n'
                printf '  -shallow  reduce to depth=1 after install (default for own clones)\n'
                return 0 ;;
        esac
    done

    _sr_pick install || return 1

    local _pass=0 _skip=0 _fail=0 _p _tmp _name _dir _url _inst _plat _extra
    local _os; _os=$(_sr_os)

    while IFS= read -r _p; do
        [ -n "$_p" ] || continue
        IFS='|' read -r _name _dir _url _inst _plat _extra <<EOF
$(_sr_row "$_p")
EOF
        _dir=$(_sr_paths "$_dir")
        printf '\n--- %s\n' "$_name"
        if [ -d "$_dir/.git" ]; then
            printf 'already installed at %s -- skipped (use superupdate to update)\n' "$_dir"
            _skip=$((_skip+1)); continue
        fi
        if [ "$_plat" != any ] && [ "$_plat" != "$_os" ]; then
            printf '%s is %s-only -- skipped\n' "$_name" "$_plat"
            _skip=$((_skip+1)); continue
        fi
        if [ "$_inst" = "-" ]; then
            # no unquoted "$_depth" -- zsh would pass "--depth 1" as one argument
            if { [ "$_mode" = full ] && git clone "$_url" "$_dir"; } \
               || { [ "$_mode" != full ] && git clone --depth 1 "$_url" "$_dir"; }; then
                # repo without a one-line installer: run its root install.sh if it has one
                if [ -f "$_dir/install.sh" ] && [ "$_name" != dockersource ]; then
                    printf 'running %s/install.sh ...\n' "$_dir"
                    _sr_run "$_dir/install.sh" || true
                fi
                _pass=$((_pass+1))
            else
                printf '%s: FAILED\n' "$_name" >&2; _fail=$((_fail+1)); continue
            fi
        else
            # Download first, then run with a real stdin so interactive installers work
            _tmp=$(mktemp "${TMPDIR:-/tmp}/superinstall.XXXXXX") || { _fail=$((_fail+1)); continue; }
            if curl -fsSL "$_inst" -o "$_tmp" && _sr_run "$_tmp"; then
                _pass=$((_pass+1))
            else
                printf '%s: FAILED\n' "$_name" >&2; _fail=$((_fail+1))
                rm -f "$_tmp"; continue
            fi
            rm -f "$_tmp"
        fi
        [ -n "$_mode" ] && _sr_depth "$_dir" "$_mode"
    done <<EOF
$_SR_PICKED
EOF

    printf '\nsuperinstall: installed %d  skipped %d  failed %d\n' "$_pass" "$_skip" "$_fail"
    case "$_SR_PICKED" in
        *alias*) printf 'Restart the shell (or: exec $SHELL) to pick up alias changes.\n' ;;
    esac
    [ "$_fail" -eq 0 ]
}

# Wipe local repos and everything they deployed — interactive picker, confirm by typing WIPE
superwipe() {
    case "${1:-}" in
        -h|--help)
            printf 'Usage: superwipe\n'
            printf '  lists all known repos, marks the installed ones, deletes your picks\n'
            printf '  removes the repo directory plus the dotfiles/launchers it deployed\n'
            return 0 ;;
    esac

    _sr_pick wipe || return 1

    local _pass=0 _fail=0 _p _targets="" _name _dir _url _inst _plat _extra
    while IFS= read -r _p; do
        [ -n "$_p" ] || continue
        IFS='|' read -r _name _dir _url _inst _plat _extra <<EOF
$(_sr_row "$_p")
EOF
        _targets="$_targets$(_sr_paths "$_dir")
$(_sr_paths "$_extra")
"
    done <<EOF
$_SR_PICKED
EOF
    _targets=$(printf '%s' "$_targets" | sed '/^$/d')

    printf '\nThese paths will be DELETED:\n'
    while IFS= read -r _p; do
        if [ -e "$_p" ] || [ -L "$_p" ]; then printf '  %s\n' "$_p"; fi
    done <<EOF
$_targets
EOF
    case "$_SR_PICKED" in
        *alias*) printf '\nWARNING: wiping alias removes this shell config (including superwipe itself).\n' ;;
    esac

    printf '\nType WIPE to confirm: '
    local _c; read -r _c
    [ "$_c" = WIPE ] || { printf 'Aborted -- nothing deleted.\n'; return 1; }

    while IFS= read -r _p; do
        if [ -e "$_p" ] || [ -L "$_p" ]; then
            if rm -rf "$_p"; then printf '  removed %s\n' "$_p"; _pass=$((_pass+1))
            else printf '  FAILED  %s\n' "$_p" >&2; _fail=$((_fail+1)); fi
        fi
    done <<EOF
$_targets
EOF

    printf '\nsuperwipe: wiped %d paths  failed %d\n' "$_pass" "$_fail"
    case "$_SR_PICKED" in
        *alias*) printf 'Re-install with: curl -fsSL https://raw.githubusercontent.com/refap3/alias/master/install.sh | bash\n' ;;
    esac
    [ "$_fail" -eq 0 ]
}

# Open man page for a local repo; partial match for repo and section. -l lists sections. e.g. manr de nw  manr dock -l
manr() {
    local _repos=(alias deb dockersource macscp mdedit)
    local _q="${1:-}" _sec="${2:-}" _match="" _r _n=0
    if [ -z "$_q" ]; then
        printf 'Usage: manr <repo> [section]\nRepos: %s\n' "${_repos[*]}" >&2; return 1
    fi
    for _r in "${_repos[@]}"; do
        case "$_r" in *"$_q"*) _match="$_r"; _n=$((_n+1)) ;; esac
    done
    if [ "$_n" -eq 0 ]; then
        printf 'manr: no repo matches "%s". Valid: %s\n' "$_q" "${_repos[*]}" >&2; return 1
    elif [ "$_n" -gt 1 ]; then
        printf 'manr: "%s" is ambiguous — be more specific\n' "$_q" >&2; return 1
    fi
    if [ "$_sec" = "-l" ]; then
        local _f="$HOME/$_match/man/man1/$_match.1"
        awk '/^\.SH / { print substr($0,5) } /^\.SS / { print "  " substr($0,5) }' "$_f"
        return 0
    fi
    if [ -n "$_sec" ]; then
        MANPAGER="less +/$(printf '%s' "$_sec" | tr '[:lower:]' '[:upper:]')" man "$_match"
    else
        man "$_match"
    fi
}

# Show one-line help for every alias and function (from source-file comments); optional filter string
alh() {
    local out
    out=$(awk '
        /^[ \t]*#/ {
            sub(/^[ \t]*#[ \t]?/, ""); last_comment = $0; next
        }
        /^alias [a-zA-Z]/ {
            name = $2; sub(/=.*/, "", name)
            if (name != "" && last_comment != "") print name "\t" last_comment
            last_comment = ""; next
        }
        /^[a-zA-Z][a-zA-Z0-9_]*[ \t]*\(\)/ {
            name = $1; sub(/[ \t]*\(\).*/, "", name)
            if (name != "" && last_comment != "") print name "\t" last_comment
            last_comment = ""; next
        }
        { last_comment = "" }
    ' "$DOTFILES"/*alias*.zsh "$DOTFILES"/jump.sh | sort | awk -F'\t' '{printf "%-20s %s\n", $1, $2}')
    if [ -n "${1:-}" ]; then
        echo "$out" | grep -i "$1"
    else
        echo "$out"
    fi
}

# Repeatedly run a command (or commands), clearing the screen between runs (ESC or Ctrl-C to stop)
# Optional first arg: wait time as <n>s (e.g. 5s); default 2s.
# Use + to separate multiple commands. Example: loop ls   loop 5s ls + pwd
loop() {
    local _wait=2
    case "${1:-}" in
        [0-9]*s) _wait="${1%s}"; shift ;;
    esac

    # Build command string; '+' acts as ';' separator so no shell quoting needed
    local _cmd="" _arg
    for _arg in "$@"; do
        case "$_arg" in
            "+") _cmd="${_cmd% }; " ;;
            *)   _cmd="${_cmd}${_arg} " ;;
        esac
    done
    _cmd="${_cmd% }"

    local _old_tty _key
    _old_tty=$(stty -g 2>/dev/null)
    stty cbreak -echo 2>/dev/null
    trap 'stty "$_old_tty" 2>/dev/null; trap - INT TERM; return' INT TERM

    while true; do
        clear
        eval "$_cmd"
        local _i=0
        while [ "$_i" -lt "$((_wait * 10))" ]; do
            _key=""
            if [ -n "$ZSH_VERSION" ]; then
                read -t 0.1 -k 1 _key 2>/dev/null || true
            else
                read -t 0.1 -n 1 _key 2>/dev/null || true
            fi
            [ "$_key" = $'\e' ] && { stty "$_old_tty" 2>/dev/null; trap - INT TERM; return; }
            _i=$((_i + 1))
        done
    done

    stty "$_old_tty" 2>/dev/null
    trap - INT TERM
}

# Like loop but keeps output — no clear screen between runs (ESC or Ctrl-C to stop)
# Same syntax as loop: loopk [<n>s] <cmd> [+ <cmd> ...]
loopk() {
    local _wait=2
    case "${1:-}" in
        [0-9]*s) _wait="${1%s}"; shift ;;
    esac

    local _cmd="" _arg
    for _arg in "$@"; do
        case "$_arg" in
            "+") _cmd="${_cmd% }; " ;;
            *)   _cmd="${_cmd}${_arg} " ;;
        esac
    done
    _cmd="${_cmd% }"

    local _old_tty _key
    _old_tty=$(stty -g 2>/dev/null)
    stty cbreak -echo 2>/dev/null
    trap 'stty "$_old_tty" 2>/dev/null; trap - INT TERM; return' INT TERM

    while true; do
        eval "$_cmd"
        local _i=0
        while [ "$_i" -lt "$((_wait * 10))" ]; do
            _key=""
            if [ -n "$ZSH_VERSION" ]; then
                read -t 0.1 -k 1 _key 2>/dev/null || true
            else
                read -t 0.1 -n 1 _key 2>/dev/null || true
            fi
            [ "$_key" = $'\e' ] && { stty "$_old_tty" 2>/dev/null; trap - INT TERM; return; }
            _i=$((_i + 1))
        done
    done

    stty "$_old_tty" 2>/dev/null
    trap - INT TERM
}
