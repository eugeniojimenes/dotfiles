#!/usr/bin/env bash
# Claude Code status line. Mirrors Starship-style prompt info.
input=$(cat)

cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd')
model=$(echo "$input" | jq -r '.model.display_name // ""')
used=$(echo "$input" | jq -r '.context_window.used_percentage // empty')

# Shorten home directory to ~/
case "$cwd" in
  "$HOME") short_cwd="~/" ;;
  "$HOME"/*) short_cwd="~/${cwd#"$HOME"/}" ;;
  *) short_cwd="$cwd" ;;
esac

# Git branch (skip optional locks to avoid conflicts)
branch=""
if git -C "$cwd" rev-parse --is-inside-work-tree &>/dev/null 2>&1; then
  branch=$(git -C "$cwd" -c core.hooksPath=/dev/null symbolic-ref --short HEAD 2>/dev/null ||
    git -C "$cwd" rev-parse --short HEAD 2>/dev/null)
fi

# Build output
parts=()

# directory + branch
if [ -n "$branch" ]; then
  parts+=("$(printf '\033[34m%s\033[0m \033[32m \033[0m\033[32m%s\033[0m' "$short_cwd" "$branch")")
else
  parts+=("$(printf '\033[34m%s\033[0m' "$short_cwd")")
fi

# model
if [ -n "$model" ]; then
  parts+=("$(printf '\033[33m%s\033[0m' "$model")")
fi

# context usage
if [ -n "$used" ]; then
  used_int=$(printf '%.0f' "$used")
  if [ "$used_int" -ge 80 ]; then
    color='\033[31m' # red
  elif [ "$used_int" -ge 50 ]; then
    color='\033[33m' # yellow
  else
    color='\033[32m' # green
  fi
  parts+=("$(printf "${color}ctx:%d%%\033[0m" "$used_int")")
fi

# Mode flags of the caveman and ponytail plugins. Both keep one live mode per session (caveman) or project
# (ponytail) beside a shared flag the last writer wins, so concurrent sessions read their own file first.
cfg="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
session_id=$(echo "$input" | jq -r '.session_id // ""')
# The id becomes a path: anything outside [A-Za-z0-9_-] or over 128 chars = no per-session file.
case "$session_id" in *[!A-Za-z0-9_-]*) session_id="" ;; esac
[ "${#session_id}" -gt 128 ] && session_id=""
project_dir=$(echo "$input" | jq -r '.workspace.project_dir // ""')

# First 64 bytes, lower-cased, only a-z 0-9 -: blocks terminal escapes. Missing file or symlink = empty.
read_flag() {
  [ -f "$1" ] && [ ! -L "$1" ] || return 0
  head -c 64 "$1" 2>/dev/null | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9-'
}

caveman_flag="$cfg/.caveman-active"
if [ -n "$session_id" ] && [ -f "$cfg/.caveman-sessions/$session_id.mode" ]; then
  caveman_flag="$cfg/.caveman-sessions/$session_id.mode"
fi
# No allowlist: mode names change between plugin versions. Default mode `caveman` = bare badge.
caveman_mode=$(read_flag "$caveman_flag")
case "$caveman_mode" in
  '' | off) ;;
  caveman) parts+=("$(printf '\033[38;5;172m[CAVEMAN]\033[0m')") ;;
  *) parts+=("$(printf '\033[38;5;172m[CAVEMAN:%s]\033[0m' "${caveman_mode^^}")") ;;
esac

ponytail_flag="$cfg/.ponytail-active"
if [ -n "$project_dir" ]; then
  project_flag="$cfg/ponytail-modes/$(printf '%s' "$project_dir" | sha256sum | cut -d' ' -f1)"
  [ -f "$project_flag" ] && ponytail_flag=$project_flag
fi
ponytail_mode=$(read_flag "$ponytail_flag")
case "$ponytail_mode" in
  lite | full | ultra) parts+=("$(printf '\033[38;5;108m[PONYTAIL:%s]\033[0m' "${ponytail_mode^^}")") ;;
esac

# Join with separator
printf '%s' "${parts[0]}"
for part in "${parts[@]:1}"; do
  printf ' | %s' "$part"
done
printf '\n'
