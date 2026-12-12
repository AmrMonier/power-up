#!/usr/bin/env bash
# Interactive arrow-key menus in plain bash (no dependencies). Sourced by
# common.sh. Menus draw on /dev/tty, so they also work inside $( … ).
#
#   ↑/↓ or j/k  move          ←/→ or h/l  previous/next section
#   space       tick/untick   a / n       select all / none
#   enter       confirm       q or Esc    quit
#
# When there is no interactive terminal (piped input, CI), every menu falls
# back to typing numbers, so scripts can still be driven non-interactively.
#
# Low-level API — set these globals, then call menu_run:
#   MENU_TITLE     heading shown above the list (may contain \n for a short
#                  explanation under the heading)
#   MENU_LABELS    item names                       (array, required)
#   MENU_DESCS     one-line descriptions            (array, optional)
#   MENU_GROUPS    section name per item            (array, optional)
#   MENU_TAGS      short note per item, e.g. "installed" (array, optional)
#   MENU_CHECKED   1/0 per item, the starting ticks (array, optional)
#   MENU_MODE      multi | single
#   MENU_CURSOR    index the cursor starts on (single: the default choice)
#   MENU_MIN       minimum number of ticks to confirm (multi, default 0)
# Prints the chosen indexes (0-based, space-separated) and returns 0, or
# returns 1 when the user quits.
#
# Simple wrappers:
#   choose_one  "Title" DEFAULT_INDEX "Option" "Option" …   → prints index
#   choose_many "Title" MIN "1 0 …" "Option" "Option" …    → prints indexes

_dim='\033[2m'
_rev='\033[7m'

menu_is_interactive() {
    [ -t 0 ] && { : > /dev/tty; } 2> /dev/null
}

_menu_cleanup() {
    printf '\033[?25h\033[?1049l' > /dev/tty  # show cursor, leave alternate screen
}

_menu_read_key() {
    local key rest=""
    IFS= read -rsn1 key < /dev/tty || { echo quit; return; }
    if [ "$key" = $'\e' ]; then
        IFS= read -rsn2 -t 0.05 rest < /dev/tty || true
        key+=$rest
    fi
    case "$key" in
        $'\e[A' | $'\eOA' | k) echo up ;;
        $'\e[B' | $'\eOB' | j) echo down ;;
        $'\e[C' | $'\eOC' | l) echo right ;;
        $'\e[D' | $'\eOD' | h) echo left ;;
        ' ') echo space ;;
        '') echo enter ;;
        a | A) echo all ;;
        n | N) echo none ;;
        q | Q | $'\e') echo quit ;;
        *) echo other ;;
    esac
}

# Rows on screen: section headers and items. Built once per menu.
_menu_build_rows() {
    local i last="__none__" group
    _ROW_ITEM=()   # item index, or -1 for a header
    _ROW_TEXT=()   # header text
    _ITEM_ROW=()
    for i in "${!MENU_LABELS[@]}"; do
        group=${MENU_GROUPS[$i]:-}
        if [ -n "$group" ] && [ "$group" != "$last" ]; then
            _ROW_ITEM+=(-1)
            _ROW_TEXT+=("$group")
            last=$group
        fi
        _ITEM_ROW[$i]=${#_ROW_ITEM[@]}
        _ROW_ITEM+=("$i")
        _ROW_TEXT+=("")
    done
}

_menu_draw() {
    local cols lines height top_want r end i out="" count=0 label desc tag pad box pointer avail name_w=0
    cols=$(tput cols 2> /dev/null || echo 80)
    lines=$(tput lines 2> /dev/null || echo 24)
    local title_lines=${MENU_TITLE//[^$'\n']/}
    height=$((lines - 6 - ${#title_lines}))
    ((height < 3)) && height=3

    # Keep the cursor (and its section header) inside the visible window.
    local cur_row=${_ITEM_ROW[$_cursor]}
    top_want=$cur_row
    ((cur_row > 0 && _ROW_ITEM[cur_row - 1] == -1)) && top_want=$((cur_row - 1))
    ((top_want < _top)) && _top=$top_want
    ((cur_row >= _top + height)) && _top=$((cur_row - height + 1))
    ((_top < 0)) && _top=0

    for label in "${MENU_LABELS[@]}"; do ((${#label} > name_w)) && name_w=${#label}; done
    for i in "${!_checked[@]}"; do ((_checked[i])) && count=$((count + 1)); done

    # First line bold; any further lines are a plain explanation.
    local heading=${MENU_TITLE%%$'\n'*} note=""
    [ "$heading" != "$MENU_TITLE" ] && note=${MENU_TITLE#*$'\n'}
    out+="\033[H${bold}${heading}${clear}\033[K\n"
    [ -n "$note" ] && out+="${note//$'\n'/\\033[K\\n}\033[K\n"
    if [ "$MENU_MODE" = multi ]; then
        out+="${_dim}↑/↓ move  ←/→ section  space select  a all  n none  enter confirm  q quit${clear}\033[K\n"
    else
        out+="${_dim}↑/↓ move  enter confirm  q quit${clear}\033[K\n"
    fi
    if ((_top > 0)); then out+="${_dim}  ↑ more${clear}\033[K\n"; else out+="\033[K\n"; fi

    end=$((_top + height))
    ((end > ${#_ROW_ITEM[@]})) && end=${#_ROW_ITEM[@]}
    for ((r = _top; r < end; r++)); do
        i=${_ROW_ITEM[$r]}
        if ((i == -1)); then
            out+="  ${magenta}${bold}${_ROW_TEXT[$r]}${clear}\033[K\n"
            continue
        fi
        label=${MENU_LABELS[$i]}
        desc=${MENU_DESCS[$i]:-}
        tag=${MENU_TAGS[$i]:-}
        printf -v pad '%*s' $((name_w - ${#label})) ''
        if [ "$MENU_MODE" = multi ]; then
            if ((_checked[i])); then box="[${green}x${clear}]"; else box="[ ]"; fi
        else
            if ((i == _cursor)); then box="(${green}•${clear})"; else box="( )"; fi
        fi
        # Trim the description so the line never wraps.
        avail=$((cols - 9 - name_w - (${#tag} ? ${#tag} + 3 : 0)))
        ((avail < 0)) && avail=0
        ((${#desc} > avail)) && desc="${desc:0:$((avail > 1 ? avail - 1 : 0))}…"
        if ((i == _cursor)); then
            pointer="${cyan}❯${clear}"
            name="${cyan}${bold}${label}${clear}"
        else
            pointer=" "
            name=$label
        fi
        out+="  ${pointer} ${box} ${name}${pad}  ${_dim}${desc}${clear}"
        [ -n "$tag" ] && out+="  ${yellow}(${tag})${clear}"
        out+="\033[K\n"
    done

    if ((end < ${#_ROW_ITEM[@]})); then out+="${_dim}  ↓ more${clear}\033[K\n"; else out+="\033[K\n"; fi
    if [ "$MENU_MODE" = multi ]; then
        out+="${count} selected"
    fi
    [ -n "$_message" ] && out+="  ${red}${_message}${clear}"
    out+="\033[K\033[J"
    printf '%b' "$out" > /dev/tty
}

# Index of the first item in the next (+1) or previous (-1) section.
_menu_jump_section() {
    local dir=$1 i group=${MENU_GROUPS[$_cursor]:-} n=${#MENU_LABELS[@]}
    if ((dir > 0)); then
        for ((i = _cursor + 1; i < n; i++)); do
            [ "${MENU_GROUPS[$i]:-}" != "$group" ] && { _cursor=$i; return; }
        done
    else
        # Go to the start of this section, or of the previous one if already there.
        i=$_cursor
        while ((i > 0)) && [ "${MENU_GROUPS[$((i - 1))]:-}" = "$group" ]; do i=$((i - 1)); done
        if ((i == _cursor && i > 0)); then
            group=${MENU_GROUPS[$((i - 1))]:-}
            i=$((i - 1))
            while ((i > 0)) && [ "${MENU_GROUPS[$((i - 1))]:-}" = "$group" ]; do i=$((i - 1)); done
        fi
        _cursor=$i
    fi
}

menu_run() {
    local n=${#MENU_LABELS[@]} key i result=() count
    MENU_MODE=${MENU_MODE:-multi}
    _cursor=${MENU_CURSOR:-0}
    _top=0
    _message=""
    _checked=()
    for ((i = 0; i < n; i++)); do _checked[i]=${MENU_CHECKED[$i]:-0}; done
    _menu_build_rows

    trap '_menu_cleanup; exit 130' INT TERM
    printf '\033[?1049h\033[?25l' > /dev/tty  # alternate screen, hide cursor

    while true; do
        _menu_draw
        _message=""
        key=$(_menu_read_key)
        case "$key" in
            up)    ((_cursor > 0)) && _cursor=$((_cursor - 1)) ;;
            down)  ((_cursor < n - 1)) && _cursor=$((_cursor + 1)) ;;
            right) [ "$MENU_MODE" = multi ] && _menu_jump_section 1 ;;
            left)  [ "$MENU_MODE" = multi ] && _menu_jump_section -1 ;;
            space) [ "$MENU_MODE" = multi ] && _checked[_cursor]=$((1 - _checked[_cursor])) ;;
            all)   [ "$MENU_MODE" = multi ] && for ((i = 0; i < n; i++)); do _checked[i]=1; done ;;
            none)  [ "$MENU_MODE" = multi ] && for ((i = 0; i < n; i++)); do _checked[i]=0; done ;;
            quit)
                _menu_cleanup
                trap - INT TERM
                return 1
                ;;
            enter)
                if [ "$MENU_MODE" = single ]; then
                    result=("$_cursor")
                    break
                fi
                count=0
                for ((i = 0; i < n; i++)); do ((_checked[i])) && count=$((count + 1)); done
                if ((count < ${MENU_MIN:-0})); then
                    _message="Select at least ${MENU_MIN} item(s) with space first"
                    continue
                fi
                for ((i = 0; i < n; i++)); do ((_checked[i])) && result+=("$i"); done
                break
                ;;
        esac
    done

    _menu_cleanup
    trap - INT TERM
    echo "${result[*]}"
}

# ── Wrappers with a typed fallback ────────────────────────────────────────────

# choose_one "Title" DEFAULT_INDEX "Option" … → prints the chosen index.
choose_one() {
    local title=$1 default=$2 answer i
    shift 2
    if menu_is_interactive; then
        MENU_TITLE=$title MENU_MODE=single MENU_CURSOR=$default MENU_MIN=0
        MENU_LABELS=("$@") MENU_DESCS=() MENU_GROUPS=() MENU_TAGS=() MENU_CHECKED=()
        menu_run
        return
    fi
    {
        echo -e "\n${bold}${title}${clear}"
        for i in $(seq 1 $#); do echo "  $i) ${!i}"; done
    } >&2
    read -r -p "Choose [$((default + 1))]: " answer
    answer=${answer:-$((default + 1))}
    if [[ "$answer" =~ ^[0-9]+$ ]] && ((answer >= 1 && answer <= $#)); then
        echo $((answer - 1))
    else
        echo "$default"
    fi
}

# choose_many "Title" MIN "1 0 1 …" "Option" … → prints chosen indexes.
choose_many() {
    local title=$1 min=$2 checked=$3 answer choice i result=()
    shift 3
    if menu_is_interactive; then
        MENU_TITLE=$title MENU_MODE=multi MENU_CURSOR=0 MENU_MIN=$min
        MENU_LABELS=("$@") MENU_DESCS=() MENU_GROUPS=() MENU_TAGS=()
        read -r -a MENU_CHECKED <<< "$checked"
        menu_run
        return
    fi
    {
        echo -e "\n${bold}${title}${clear}  (space-separated numbers, Enter for the defaults)"
        for i in $(seq 1 $#); do echo "  $i) ${!i}"; done
    } >&2
    read -r -p "> " answer
    if [ -z "$answer" ]; then
        read -r -a MENU_CHECKED <<< "$checked"
        for i in "${!MENU_CHECKED[@]}"; do ((MENU_CHECKED[i])) && result+=("$i"); done
    else
        for choice in ${answer//,/ }; do
            [[ "$choice" =~ ^[0-9]+$ ]] && ((choice >= 1 && choice <= $#)) && result+=($((choice - 1)))
        done
    fi
    echo "${result[*]}"
}
