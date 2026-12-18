# ~/.jump.sh — cd wrapper and j (jump) function for bash and zsh
#
# Cross-shell: avoids zsh-specific modifiers (:l, :A, :h, nested ${})
# and avoids zsh's 1-based vs bash's 0-based array indexing.

# cd wrapper — caches visited directories to ~/.jumplocations
cd() {
    builtin cd "$@" && {
        local dir="$PWD"
        local cache="$HOME/.jumplocations"
        if [ ! -f "$cache" ] || ! grep -qxF "$dir" "$cache"; then
            echo "$dir" >> "$cache"
        fi
    }
}

# Helper: return the nth positional argument (1-based) — avoids index-base differences
_j_nth() {
    local n=$1; shift
    local i=0
    for item; do
        i=$((i+1))
        [ "$i" -eq "$n" ] && { printf '%s' "$item"; return; }
    done
}

# j — jump to a previously-visited directory by partial folder name
j() {
    local cache="$HOME/.jumplocations"

    # -d / --delete-current: remove $PWD from cache
    if [ "$1" = "-d" ] || [ "$1" = "--delete-current" ]; then
        [ ! -f "$cache" ] && echo "No cache file found." && return 1
        local found=0 tmp="" line
        while IFS= read -r line; do
            if [ "$line" = "$PWD" ]; then found=1
            else tmp="${tmp}${line}"$'\n'
            fi
        done < "$cache"
        printf '%s' "$tmp" > "$cache"
        [ "$found" = "1" ] && echo "Removed: $PWD" || echo "Not in cache: $PWD"
        return 0
    fi

    # -dr / --delete-current-recursive: remove $PWD and all subdirectories
    if [ "$1" = "-dr" ] || [ "$1" = "--delete-current-recursive" ]; then
        [ ! -f "$cache" ] && echo "No cache file found." && return 1
        local count=0 tmp="" line
        while IFS= read -r line; do
            case "$line" in
                "$PWD"|"$PWD"/*) count=$((count+1)) ;;
                *) tmp="${tmp}${line}"$'\n' ;;
            esac
        done < "$cache"
        printf '%s' "$tmp" > "$cache"
        echo "Removed $count director$([ "$count" -eq 1 ] && echo y || echo ies) under $PWD"
        return 0
    fi

    if [ -z "$1" ]; then
        echo "Usage: j <partial-folder-name>"
        echo "       j -d  | --delete-current            remove current dir from jump cache"
        echo "       j -dr | --delete-current-recursive  remove current dir and all subdirs"
        return 1
    fi

    local query
    query=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')

    if [ ! -f "$cache" ]; then
        echo "No cached locations found."
        return 1
    fi

    local -a matches=()
    local -a cleaned=()
    local line segment

    while IFS= read -r line; do
        [ -z "$line" ] && continue
        if [ -d "$line" ]; then
            cleaned+=("$line")
            segment=$(basename "$line" | tr '[:upper:]' '[:lower:]')
            case "$segment" in
                *"$query"*) matches+=("$line") ;;
            esac
        fi
        # Entries for non-existent dirs are silently dropped
    done < "$cache"

    # Rewrite cache: existing dirs only, deduplicated, preserving order
    printf '%s\n' "${cleaned[@]}" | awk '!seen[$0]++' > "$cache"

    local count=${#matches[@]}

    if [ "$count" -eq 0 ]; then
        echo "No match found for: $1"
        return 1
    elif [ "$count" -eq 1 ]; then
        builtin cd "$(_j_nth 1 "${matches[@]}")" && pwd
    else
        echo "Multiple matches:"
        local i=1
        while [ "$i" -le "$count" ]; do
            echo "  $i) $(_j_nth "$i" "${matches[@]}")"
            i=$((i+1))
        done
        printf 'Select [1-%d]: ' "$count"
        local selection
        read -r selection
        case "$selection" in
            '') return 1 ;;  # Return alone = cancel, silently
            *[!0-9]*)
                echo "Invalid selection."
                return 1
                ;;
        esac
        if [ "$selection" -ge 1 ] && [ "$selection" -le "$count" ]; then
            builtin cd "$(_j_nth "$selection" "${matches[@]}")" && pwd
        else
            echo "Invalid selection."
            return 1
        fi
    fi
}

# ---------------------------------------------------------------------------
# jcc — jump to a named (/rename'd) Claude Code session
#
# Table: ~/.jumpsessions (TSV: sid name cwd created modified desc mtime search)
# Synced from ~/.claude/projects/*/*.jsonl on every jcc call. Every session is
# recorded; name is empty unless set by /rename. search = AI titles + first and
# last prompt, used when no name matches. Named rows stay after Claude Code
# prunes the transcript, unnamed rows are dropped then. Sessions removed with
# jcc -d are listed in ~/.jumpsessions.ignore and never re-added.
# ---------------------------------------------------------------------------

# Helper: sync ~/.jumpsessions from Claude Code transcripts, then print named
# rows whose name contains $2 (case-insensitive; empty = all), newest first.
# mode "match" only: if no name matches, print rows (named or not) whose
# description/prompts contain every word of $2 instead.
# mode "all": named and unnamed rows matching by name or description words.
# mode "ignored": like "all", but over the sessions removed with jcc -d.
# Output: sid<TAB>name<TAB>cwd<TAB>created<TAB>modified<TAB>desc<TAB>gone(0/1)<TAB>kind(n=name, d=description)
_jcc_query() {
    python3 -I - "$1" "$2" <<'PY'
import os, sys, glob, json, datetime
mode, query = sys.argv[1], sys.argv[2].lower()
home = os.path.expanduser("~")
table, ignore_f = home + "/.jumpsessions", home + "/.jumpsessions.ignore"
proj = os.environ.get("CLAUDE_CONFIG_DIR", home + "/.claude") + "/projects"
clean = lambda s: " ".join(str(s or "").split())

def local(ts):
    try:
        return datetime.datetime.fromisoformat(ts.replace("Z", "+00:00")).astimezone().strftime("%Y-%m-%d %H:%M")
    except Exception:
        return ""

rows = {}
if os.path.exists(table):
    for l in open(table, encoding="utf-8", errors="replace"):
        p = l.rstrip("\n").split("\t")
        if len(p) == 7:  # pre-search table format: force a re-parse
            p[6] = ""
            p.append("")
        if len(p) == 8:
            rows[p[0]] = p
ignore = set()
if os.path.exists(ignore_f):
    ignore = {l.strip() for l in open(ignore_f) if l.strip()}

def parse(f, sid, mt):
    """Read one transcript; return a table row, or None if it has no cwd/name/description."""
    name = cwd = first = last = ai = prompt = lastp = ""
    ais = []
    for l in open(f, encoding="utf-8", errors="replace"):
        quick = '"custom-title"' in l or '"ai-title"' in l or '"last-prompt"' in l
        if not quick and cwd and prompt and '"timestamp"' not in l:
            continue
        try:
            d = json.loads(l)
        except Exception:
            continue
        t = d.get("type")
        if t == "custom-title":
            name = clean(d.get("customTitle"))
        elif t == "ai-title":
            ai = clean(d.get("aiTitle"))
            if ai and ai not in ais:
                ais.append(ai)
        elif t == "last-prompt":
            lastp = clean(d.get("lastPrompt"))
        if d.get("cwd") and not cwd:
            cwd = d["cwd"]
        ts = d.get("timestamp")
        if ts:
            first = first or ts
            last = ts
        if t == "user" and not prompt and not d.get("isMeta"):
            c = (d.get("message") or {}).get("content")
            if isinstance(c, list):
                c = " ".join(x.get("text", "") for x in c if isinstance(x, dict) and x.get("type") == "text")
            c = clean(c)
            if c and not c.startswith("<"):
                prompt = c
    desc = ai or prompt
    if not cwd or not (name or desc):
        return None
    if len(desc) > 70:
        desc = desc[:67] + "..."
    search = clean(" ".join(ais + [prompt[:300], lastp[:300]]))
    return [sid, name, cwd, local(first), local(last), desc, mt, search]

files = {}
for f in glob.glob(proj + "/*/*.jsonl"):
    sid = os.path.basename(f)[:-6]
    files[sid] = f
    if sid in ignore:
        continue
    mt = str(int(os.path.getmtime(f)))
    if sid in rows and rows[sid][6] == mt:
        continue
    r = parse(f, sid, mt)
    if r:
        rows[sid] = r

for sid in list(rows):
    if sid in ignore or (not rows[sid][1] and sid not in files):
        del rows[sid]
out = sorted(rows.values(), key=lambda r: r[4], reverse=True)
tmp = table + ".tmp"
with open(tmp, "w", encoding="utf-8") as fh:
    for r in out:
        fh.write("\t".join(r) + "\n")
os.replace(tmp, table)

words = query.split()
if mode == "ignored":  # sessions removed with jcc -d, details read again from their transcripts
    out = []
    for sid in sorted(ignore):
        r = parse(files[sid], sid, "") if sid in files else None
        out.append(r or [sid, "", "", "", "", "(id " + sid + ")", "", ""])
    out.sort(key=lambda r: r[4], reverse=True)
    mode = "all"
if mode == "all":  # named and unnamed: name contains query, or every word in description/prompts
    hits = [(r, "n") for r in out if (r[1] and query in r[1].lower())
            or all(w in (r[1] + " " + r[5] + " " + r[7]).lower() for w in words)]
else:
    hits = [(r, "n") for r in out if r[1] and query in r[1].lower()]
if not hits and query and mode == "match":
    hits = [(r, "d") for r in out if all(w in (r[5] + " " + r[7]).lower() for w in words)]
for r, kind in hits:
    print("\t".join(r[:6] + ["0" if r[0] in files else "1", kind]))
PY
}

# Helper: print numbered list of _jcc_query rows (stdin) — name, dir, times, description
_jcc_list() {
    awk -F'\t' '{
        home = ENVIRON["HOME"]; dir = $3
        if (index(dir, home) == 1) dir = "~" substr(dir, length(home) + 1)
        name = ($2 == "" ? "(unnamed)" : $2)
        printf "  %2d) %-24s %s%s\n", NR, name, dir, ($7 == "1" ? "  [transcript gone]" : "")
        if ($4 != "") printf "      created %s   modified %s\n", $4, $5
        if ($6 != "") printf "      %s\n", $6
    }'
}

# Jump to a named (/rename) Claude Code session (no name match: search descriptions): cd to its dir, put cdspr <id> on the prompt; -d remove, -u restore, -l list, -a include unnamed
jcc() {
    command -v python3 >/dev/null 2>&1 || { echo "jcc: python3 not found"; return 1; }
    local del=0 list=0 all=0 undel=0 query="" res count sel row sid name dir cmd arg flags c mode
    for arg in "$@"; do
        case "$arg" in
            -h|--help)
                echo "Usage: jcc <partial-session-name>   cd to session dir, put 'cdspr <id>' on the prompt"
                echo "                                    no name matches: searches descriptions/prompts of all sessions"
                echo "       jcc -l | --list [name]       list named sessions"
                echo "       jcc -d | --delete [name]     remove a session from the table"
                echo "       jcc -u | --undelete [name]   restore a session removed with -d"
                echo "       -a | --all                   with -l, -d or the menu: include unnamed sessions"
                echo "                                    (name, or every word in description/prompts)"
                echo "Flags combine: jcc -la, jcc -l -a docker"
                echo "Sessions are named with /rename inside Claude Code; table: ~/.jumpsessions"
                return 0 ;;
            --list) list=1 ;;
            --delete) del=1 ;;
            --undelete) undel=1 ;;
            --all) all=1 ;;
            --*) echo "jcc: unknown option: $arg (try jcc -h)"; return 1 ;;
            -?*)
                flags="${arg#-}"
                while [ -n "$flags" ]; do
                    c="${flags%"${flags#?}"}"; flags="${flags#?}"
                    case "$c" in
                        l) list=1 ;; d) del=1 ;; a) all=1 ;; u) undel=1 ;;
                        *) echo "jcc: unknown option: -$c (try jcc -h)"; return 1 ;;
                    esac
                done ;;
            *)
                [ -n "$query" ] && { echo "jcc: one search term only (quote it: jcc \"$query $arg\")"; return 1; }
                query="$arg" ;;
        esac
    done
    [ $((list + del + undel)) -gt 1 ] && { echo "jcc: -l, -d and -u cannot be combined"; return 1; }
    mode=match; [ "$all" = "1" ] && mode=all

    # -u: pick a session removed with -d and take it off ~/.jumpsessions.ignore
    if [ "$undel" = "1" ]; then
        res=$(_jcc_query ignored "$query") || return 1
        [ -z "$res" ] && { echo "No removed sessions${query:+ matching: $query}."; return 1; }
        count=$(printf '%s\n' "$res" | wc -l | tr -d ' ')
        echo "Removed sessions:"
        printf '%s\n' "$res" | _jcc_list
        printf 'Restore [1-%d]: ' "$count"
        read -r sel
        case "$sel" in
            '') return 1 ;;  # Return alone = cancel, silently
            *[!0-9]*) echo "Invalid selection."; return 1 ;;
        esac
        if [ "$sel" -lt 1 ] || [ "$sel" -gt "$count" ]; then echo "Invalid selection."; return 1; fi
        row=$(printf '%s\n' "$res" | sed -n "${sel}p")
        sid=$(printf '%s' "$row" | cut -f1)
        name=$(printf '%s' "$row" | cut -f2)
        [ -z "$name" ] && name="(unnamed) $(printf '%s' "$row" | cut -f6)"
        command grep -vxF "$sid" "$HOME/.jumpsessions.ignore" > "$HOME/.jumpsessions.ignore.tmp"
        mv "$HOME/.jumpsessions.ignore.tmp" "$HOME/.jumpsessions.ignore"
        _jcc_query match "" >/dev/null
        echo "Restored: $name"
        return 0
    fi

    if [ "$list" = "1" ]; then
        [ "$all" = "1" ] || mode=list
        res=$(_jcc_query "$mode" "$query") || return 1
        if [ -z "$res" ]; then
            [ "$all" = "1" ] && echo "No sessions${query:+ matching: $query}." || echo "No named sessions${query:+ matching: $query}."
            return 1
        fi
        printf '%s\n' "$res" | _jcc_list
        return 0
    fi

    res=$(_jcc_query "$mode" "$query") || return 1
    if [ -z "$res" ]; then
        if [ -n "$query" ]; then echo "No session matching: $query"
        else echo "No named sessions. Use /rename inside Claude Code."; fi
        return 1
    fi
    count=$(printf '%s\n' "$res" | wc -l | tr -d ' ')
    case "$res" in
        *"$(printf '\t')d") echo "No named session matching: $query — matched description of $count session$([ "$count" -eq 1 ] || echo s):" ;;
    esac

    if [ "$count" -eq 1 ] && [ "$del" = "0" ] && [ -n "$query" ]; then
        sel=1
    else
        [ "$count" -eq 1 ] && echo "Match:" || echo "Multiple matches:"
        printf '%s\n' "$res" | _jcc_list
        if [ "$del" = "1" ]; then printf 'Remove [1-%d]: ' "$count"
        else printf 'Select [1-%d]: ' "$count"; fi
        read -r sel
        case "$sel" in
            '') return 1 ;;  # Return alone = cancel, silently
            *[!0-9]*) echo "Invalid selection."; return 1 ;;
        esac
        if [ "$sel" -lt 1 ] || [ "$sel" -gt "$count" ]; then echo "Invalid selection."; return 1; fi
    fi

    row=$(printf '%s\n' "$res" | sed -n "${sel}p")
    sid=$(printf '%s' "$row" | cut -f1)
    name=$(printf '%s' "$row" | cut -f2)
    dir=$(printf '%s' "$row" | cut -f3)
    [ -z "$name" ] && name="(unnamed) $(printf '%s' "$row" | cut -f6)"

    if [ "$del" = "1" ]; then
        echo "$sid" >> "$HOME/.jumpsessions.ignore"
        _jcc_query match "" >/dev/null
        echo "Removed: $name"
        return 0
    fi

    if [ ! -d "$dir" ]; then
        echo "jcc: directory not found: $dir"
        return 1
    fi
    cd "$dir" || return 1
    pwd
    cmd="cdspr $sid"
    if [ -n "$ZSH_VERSION" ]; then
        print -z -- "$cmd"
    else
        # bash cannot pre-fill the next prompt: show it and copy to clipboard
        echo "$cmd"
        if command -v pbcopy >/dev/null 2>&1; then printf '%s' "$cmd" | pbcopy && echo "(copied to clipboard)"
        elif command -v xclip >/dev/null 2>&1; then printf '%s' "$cmd" | xclip -selection clipboard && echo "(copied to clipboard)"
        fi
    fi
}
