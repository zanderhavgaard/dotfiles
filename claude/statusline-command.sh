#!/usr/bin/env bash
# Claude Code status line, styled as the quickshell bar's "instrument rack"
# (quickshell/bar/Panel.qml): flat panels, each a caps label beside its
# readout. The terminal background plays the bar's rail: panels are a step
# lighter (a darker rail drawn in cells looked like holes). Neutral until
# something matters: levels turn yellow/red, label included, like the bar's
# KERNEL -> REBOOT. No foot meters: Claude Code drops underline colours
# (SGR 58), and a partial underline in the text colour read as stray styling.
#   MODE normal  DIR ~/dotfiles  GIT master  DIFF +12 -3   MODEL opus 5.5
#   EFFORT high   CTX 42%  5H 31  7D 12
# Groups: mode | where (dir, git) | model | budget (context, limits).
# Panels in a group sit 1 cell apart, groups 2.
# Git panels are omitted silently outside a work tree; every other panel is
# omitted when its field is absent/null. Git runs via `git -C` on the
# session's cwd, local commands only (no fetch).

input=$(cat)

# --- One Dark, as quickshell/Theme.qml (truecolor, not the ANSI palette) ---
hex() { local h=${2#\#}; printf '\033[%s;2;%d;%d;%dm' "$1" "0x${h:0:2}" "0x${h:2:2}" "0x${h:4:2}"; }
TILE=$(hex 48 '#31353f')      # a panel: onedark bg1, a step above the terminal's bg0
LABEL=$(hex 38 '#c8ccd4')     # fgDark: caps labels
FG=$(hex 38 '#e6e8eb')        # readouts
BLUE=$(hex 38 '#61afef')      # focus
PURPLE=$(hex 38 '#c678dd')    # model family (matches the prompt border)
GREEN=$(hex 38 '#98c379')
YELLOW=$(hex 38 '#e5c07b')
RED=$(hex 38 '#e86671')
RESET=$'\033[0m'

# Single jq pass pulls every JSON-derived field at once. Each expression is
# printed on its own line and read back with mapfile (one element per line)
# rather than @tsv/read: bash's `read` treats tab as IFS whitespace and
# collapses runs of consecutive delimiters, silently dropping empty optional
# fields and shifting every later field left by one. mapfile splits strictly
# on newlines with no such collapsing, so positions stay stable regardless of
# which optional keys are absent (an absent field just becomes an empty
# line/array element).
mapfile -t sl_fields < <(echo "$input" | jq -r '
  (.model.display_name // ""),
  (.context_window.used_percentage // ""),
  (.workspace.current_dir // .cwd // ""),
  (.effort.level // ""),
  (.thinking.enabled // false),
  (.fast_mode // false),
  (.vim.mode // ""),
  (.rate_limits.five_hour.used_percentage // ""),
  (.rate_limits.seven_day.used_percentage // "")
')
model_name="${sl_fields[0]}"
used_pct="${sl_fields[1]}"
raw_cwd="${sl_fields[2]}"
effort_level="${sl_fields[3]}"
thinking_enabled="${sl_fields[4]}"
fast_mode="${sl_fields[5]}"
vim_mode="${sl_fields[6]}"
five_hour="${sl_fields[7]}"
seven_day="${sl_fields[8]}"

# --- panels and groups ---
groups=()  # finished groups
group=()   # panels of the group being built

# panel LABEL VALUE [labelColour] [background]
#   VALUE may carry its own colour escapes (no resets: the panel owns its bg)
panel() {
  local label=$1 value=$2 lc=${3:-$LABEL} bg=${4:-$TILE}
  if [ -n "$label" ]; then
    group+=("${bg}${lc} ${label^^} ${FG}${value} ${RESET}")
  else
    group+=("${bg}${FG} ${value} ${RESET}")
  fi
}

# level_panel LABEL VALUE PERCENT: coloured by level (<60 neutral, 60-85
# yellow, >85 red), the label too once it's not neutral
level_panel() {
  local c=""
  if [ "$3" -gt 85 ]; then c=$RED
  elif [ "$3" -ge 60 ]; then c=$YELLOW
  fi
  panel "$1" "${c}$2" "${c:-$LABEL}"
}

end_group() {
  [ ${#group[@]} -eq 0 ] && return
  local s=${group[0]} i
  for ((i = 1; i < ${#group[@]}; i++)); do s+=" ${group[i]}"; done
  groups+=("$s")
  group=()
}

# --- mode: a panel like the others, the readout in the mode's colour
# (normal green, insert blue, visual purple, command yellow) ---
if [ -n "$vim_mode" ]; then
  case "$vim_mode" in
    NORMAL) mode_fg=$GREEN ;;
    INSERT) mode_fg=$BLUE ;;
    VISUAL*) mode_fg=$PURPLE ;;
    COMMAND) mode_fg=$YELLOW ;;
    *) mode_fg=$FG ;;
  esac
  panel mode "${mode_fg}${vim_mode,,}"
  end_group
fi

# --- where: cwd (tilde-compressed), branch, diff stats ---
if [ -n "$raw_cwd" ]; then
  case "$raw_cwd" in
    "$HOME"/*) short_cwd="~${raw_cwd#"$HOME"}" ;;
    "$HOME") short_cwd="~" ;;
    *) short_cwd="$raw_cwd" ;;
  esac
  panel dir "$short_cwd"
fi

if [ -n "$raw_cwd" ] && git -C "$raw_cwd" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  branch=$(git -C "$raw_cwd" branch --show-current 2>/dev/null)
  if [ -z "$branch" ]; then
    branch=$(git -C "$raw_cwd" rev-parse --short HEAD 2>/dev/null)
  fi
  [ -n "$branch" ] && panel git "$branch"

  parse_stat() {
    # extracts "N insertions" / "N deletions" counts from a --shortstat line
    local stat="$1" kind="$2"
    echo "$stat" | grep -oE "[0-9]+ ${kind}" | grep -oE '[0-9]+'
  }

  unstaged=$(git -C "$raw_cwd" diff --shortstat 2>/dev/null)
  staged=$(git -C "$raw_cwd" diff --cached --shortstat 2>/dev/null)

  ins_unstaged=$(parse_stat "$unstaged" insertion); ins_unstaged=${ins_unstaged:-0}
  ins_staged=$(parse_stat "$staged" insertion); ins_staged=${ins_staged:-0}
  del_unstaged=$(parse_stat "$unstaged" deletion); del_unstaged=${del_unstaged:-0}
  del_staged=$(parse_stat "$staged" deletion); del_staged=${del_staged:-0}

  ins=$(( ins_unstaged + ins_staged ))
  del=$(( del_unstaged + del_staged ))

  if [ "$ins" -gt 0 ] || [ "$del" -gt 0 ]; then
    panel diff "${GREEN}+${ins} ${RED}-${del}"
  fi
fi
end_group

# --- model: name and effort in purple; fast / thinking join the labels, like
# the bar's "bat · ac" ---
if [ -n "$model_name" ]; then
  label=model
  [ "$fast_mode" = "true" ] && label="model · fast"
  panel "$label" "${PURPLE}${model_name,,}"
fi
if [ -n "$effort_level" ]; then
  label=effort
  [ "$thinking_enabled" = "true" ] && label="effort · think"
  panel "$label" "${PURPLE}${effort_level}"
elif [ "$thinking_enabled" = "true" ]; then
  panel think "${PURPLE}on"
fi
end_group

# --- budget: context window, 5h / 7d rate limits ---
pct_of() { printf '%.0f' "$1" 2>/dev/null; }
if [ -n "$used_pct" ]; then
  p=$(pct_of "$used_pct"); [ -n "$p" ] && level_panel ctx "${p}%" "$p"
fi
if [ -n "$five_hour" ]; then
  p=$(pct_of "$five_hour"); [ -n "$p" ] && level_panel 5h "$p" "$p"
fi
if [ -n "$seven_day" ]; then
  p=$(pct_of "$seven_day"); [ -n "$p" ] && level_panel 7d "$p" "$p"
fi
end_group

# --- join groups with a wider gap ---
out=""
for g in "${groups[@]}"; do
  if [ -z "$out" ]; then out=$g; else out+="  ${g}"; fi
done

printf '%s' "$out"
