#!/usr/bin/env bash

root=${TMS_ROOT%/}

# plain ANSI codes: the terminal palette is base16, so these follow the theme
esc=$'\033'
reset="${esc}[0m"
bold="${esc}[1m"
dim="${esc}[2m"
green="${esc}[32m"
yellow="${esc}[33m"
magenta="${esc}[35m"
cyan="${esc}[36m"
white="${esc}[37m"

pretty_path() {
    local path=$1
    if [[ -n $root && $path == "$root"/* ]]; then
        printf '%s' "${path#"$root"/}"
    else
        printf '%s' "${path/#"$HOME"/\~}"
    fi
}

# the session the picker was opened from ($TMUX ends with its id, under
# run-shell as well) and the one switch-client -l goes back to from there.
# fzf's callbacks get both passed in TMS_CURRENT and TMS_PREVIOUS
current='' previous=''
if [[ -n ${TMS_CURRENT+x} ]]; then
    current=$TMS_CURRENT previous=$TMS_PREVIOUS
elif [[ -n $TMUX ]]; then
    current=$(tmux display-message -p -t "\$${TMUX##*,}" '#{session_name}' 2>/dev/null)
    previous=$(tmux list-clients -t "\$${TMUX##*,}" -F '#{client_last_session}' 2>/dev/null | head -n 1)
fi

# the session started in a directory, if there is one
session_at() {
    local dir=$1 path name
    while IFS=$'\t' read -r path name; do
        if [[ $path == "$dir" ]]; then
            printf '%s\n' "$name"
            return 0
        fi
    done < <(tmux list-sessions -F $'#{session_path}\t#{session_name}' 2>/dev/null)
    return 1
}

# a free name for a new session in a directory. Worktree layouts check the main
# branch out as <repo>/main or <repo>/master, which is named after <repo>. While
# the name is taken by a session elsewhere, parent directories are prepended
new_session_name() {
    local dir=$1 name
    case ${dir##*/} in
    main | master) dir=${dir%/*} ;;
    esac
    name=${dir##*/}
    while tmux has-session -t="${name//[.:]/_}" 2>/dev/null && [[ $dir == /*/* ]]; do
        dir=${dir%/*}
        name=${dir##*/}_$name
    done
    printf '%s\n' "${name//[.:]/_}"
}

# git repos at any depth: only a main checkout has a .git directory,
# submodules and linked worktrees have a .git file instead. Never descends
# into anything with a .git, so repo contents (node_modules and all) are
# never traversed
repos() (
    shopt -s dotglob nullglob
    walk() {
        local dir
        for dir in "$1"/*/; do
            dir=${dir%/}
            [[ -L $dir ]] && continue
            if [[ -d $dir/.git ]]; then
                printf '%s\n' "$dir"
            elif [[ ! -e $dir/.git ]]; then
                walk "$dir"
            fi
        done
    }
    walk "$1"
)

# picker entries are <session name>\t<path>\t<display>, the name empty for a
# directory without a session yet

# most recently used first, except the current one (always the most recent),
# which goes last
session_entries() {
    local name path marker note entry tail=
    while IFS=$'\t' read -r name path; do
        case $name in
        "$current") marker="${bold}${magenta}▶ " note=" (current)" ;;
        "$previous") marker="${bold}${yellow}◀ " note=" (last)" ;;
        *) marker="${green}●${reset} ${bold}" note="" ;;
        esac
        entry="$name"$'\t'"$path"$'\t'"${marker}${name}${reset}  ${dim}$(pretty_path "$path")${note}${reset}"
        if [[ $name == "$current" ]]; then
            tail=$entry
        else
            printf '%s\n' "$entry"
        fi
    done < <(tmux list-sessions -F $'#{session_last_attached}\t#{session_name}\t#{session_path}' 2>/dev/null |
        sort -t $'\t' -k1,1nr | cut -f2-)
    [[ -z $tail ]] || printf '%s\n' "$tail"
}

# repos that have no session yet
repo_entries() {
    local taken dir
    [[ -n $root ]] || return 0
    taken=$'\n'$(tmux list-sessions -F '#{session_path}' 2>/dev/null)$'\n'
    repos "$root" | while IFS= read -r dir; do
        [[ $taken == *$'\n'"$dir"$'\n'* ]] && continue
        printf '\t%s\t  %s\n' "$dir" "${dir#"$root"/}"
    done
}

entries() {
    session_entries
    [[ $sessions_only ]] || repo_entries
}

heading() {
    printf '%s\n' "${dim}▌${reset} ${bold}$1${reset}"
}

preview() {
    local name=$1 path=$2 title=$1 status

    if [[ -z $name ]]; then
        title=$(new_session_name "$path")
        status="${yellow}✚ new"
    elif [[ $name == "$current" ]]; then
        status="${bold}${magenta}▶ current session"
    elif [[ $name == "$previous" ]]; then
        status="${bold}${yellow}◀ last session, will switch to it"
    else
        status="${green}✔ exists, will switch to it"
    fi
    heading "SELECTED"
    printf '  %s\n' "${bold}${white}${title}${reset}" "${dim}${path/#"$HOME"/\~}${reset}" "${status}${reset}" ""

    local sessions
    sessions=$(tmux list-sessions -F $'#{session_name}\t#{session_windows}\t#{?session_attached,1,}' 2>/dev/null)
    if [[ -z $sessions ]]; then
        heading "ACTIVE SESSIONS"
        printf '  %s\n' "${dim}none${reset}"
        return
    fi

    heading "ACTIVE SESSIONS ($(printf '%s\n' "$sessions" | wc -l | tr -d ' '))"
    local s windows attached marker color note
    while IFS=$'\t' read -r s windows attached; do
        note=""
        [[ -n $attached ]] && note=" attached"
        if [[ $s == "$current" ]]; then
            marker="▶"
            color="${bold}${magenta}"
            note=" current"
        elif [[ $s == "$previous" ]]; then
            marker="◀"
            color="${bold}${yellow}"
            note="${note} last"
        elif [[ $s == "$name" ]]; then
            marker="●"
            color="${bold}${green}"
        elif [[ -n $attached ]]; then
            marker="◆"
            color="${cyan}"
        else
            marker="○"
            color=""
        fi
        printf '  %b%s %-24s%b %s\n' \
            "$color" "$marker" "$s" "$reset" \
            "${dim}${windows}w${note}${reset}"
    done <<<"$sessions"
}

# the current session is never killed from here: that would close the picker
kill_session() {
    local name=$1
    [[ -n $name && $name != "$current" ]] || return 0
    tmux kill-session -t="$name"
}

open() {
    local name=$1 path=$2
    if [[ -z $name ]] && ! name=$(session_at "$path"); then
        # (decrement SHLVL so the new session's shell lands at the same level
        # as a plain tmux session instead of one higher)
        name=$(SHLVL=$((SHLVL - 1)) tmux new-session -dP -F '#{session_name}' \
            -s "$(new_session_name "$path")" -c "$path") || exit 1
    fi

    if [[ -z $TMUX ]]; then
        tmux attach -t="$name"
    else
        tmux switch-client -t="$name"
    fi
}

sessions_only=
case $1 in
--sessions)
    sessions_only=1
    shift
    ;;
esac

case $1 in
--list)
    entries
    exit 0
    ;;
--preview)
    preview "$2" "$3"
    exit 0
    ;;
--kill)
    kill_session "$2"
    exit 0
    ;;
esac

if [[ $# -eq 1 ]]; then
    path=$(CDPATH='' cd -- "$1" && pwd) || exit 1
    open "" "$path"
    exit
fi

if [[ $sessions_only ]] && ! tmux has-session 2>/dev/null; then
    echo "no active sessions"
    exit 0
fi

# how fzf calls back into this script
self=$(printf 'TMS_CURRENT=%q TMS_PREVIOUS=%q %q ' "$current" "$previous" "$0")
[[ $sessions_only ]] && self+="--sessions "

# shellcheck disable=SC2016 # $FZF_INFO is expanded by fzf
selected=$(entries | fzf-tmux -p 80%,80% -- \
    --ansi \
    --delimiter=$'\t' \
    --with-nth=3 \
    --info=inline-right \
    --info-command='printf "\033[2menter open · ctrl-x kill\033[0m  %s" "$FZF_INFO"' \
    --bind="ctrl-x:execute-silent(${self}--kill {1})+reload(${self}--list)" \
    --preview="${self}--preview {1} {2}" \
    --preview-window="up,60%,border-bottom" \
    --color="border:8,preview-border:8,separator:8")

if [[ -z $selected ]]; then
    # nothing selected
    exit 0
fi

# not read: tab is IFS whitespace, so an empty name would be skipped
name=${selected%%$'\t'*}
path=${selected#*$'\t'}
path=${path%%$'\t'*}
open "$name" "$path"
