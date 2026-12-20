#!/bin/bash
# Claude Code status line. Reads the session JSON on stdin and prints these rows:
#   session title (left out until there is one)
#   directory | branch | worktree
#   model | effort | context usage | plan usage (5 hours, 7 days)
# Plan usage is left out when there is none (Amazon Bedrock, for example).
# The title is the name given with /rename or --name, or else the generated one.
# Input fields: https://code.claude.com/docs/en/statusline
# Runs on the macOS system Bash (3.2). Needs jq.

if ! command -v jq >/dev/null 2>&1; then
  echo "statusline: jq not found"
  exit 0
fi

# One value per line; a missing value is "-". Control characters are removed so
# that a directory name cannot break the rows or send escape codes.
{
  IFS= read -r dir
  IFS= read -r worktree
  IFS= read -r model
  IFS= read -r effort
  IFS= read -r context
  IFS= read -r five_hour
  IFS= read -r seven_day
  IFS= read -r title
} < <(jq -r '
  def text: (. // "-") | tostring | gsub("[[:cntrl:]]"; "");
  def percent: if . == null then "-" else (floor | tostring) end;
  (.workspace.current_dir // .cwd | text),
  (.workspace.git_worktree // .worktree.name | text),
  (.model.display_name | text),
  (.effort.level | text),
  (.context_window.used_percentage | percent),
  (.rate_limits.five_hour.used_percentage | percent),
  (.rate_limits.seven_day.used_percentage | percent),
  (.session_name | text)
')

# An ARN is too long to show whole: keep what follows the last slash.
case "$model" in
  arn:*) model="${model##*/}" ;;
esac

# Branch name, or the short commit hash when HEAD is detached.
branch="$(git -C "$dir" branch --show-current 2>/dev/null)"
if [ -z "$branch" ]; then
  branch="$(git -C "$dir" rev-parse --short HEAD 2>/dev/null)"
fi

reset=$'\033[0m'
dim=$'\033[2m'
cyan=$'\033[36m'
green=$'\033[32m'
yellow=$'\033[33m'
red=$'\033[31m'
sep=" ${dim}|${reset} "

# Print a percentage: green below 60, yellow from 60, red from 80.
usage() {
  local color="$green"
  if [ "$1" = "-" ]; then
    printf '%s' "-"
    return
  fi
  if [ "$1" -ge 80 ]; then
    color="$red"
  elif [ "$1" -ge 60 ]; then
    color="$yellow"
  fi
  printf '%s%s%%%s' "$color" "$1" "$reset"
}

case "$dir" in
  "$HOME") dir="~" ;;
  "$HOME"/*) dir="~${dir#"$HOME"}" ;;
esac

if [ -n "$title" ] && [ "$title" != "-" ]; then
  printf '%s\n' "$title"
fi
printf '%s\n' "${cyan}${dir}${reset}${sep}branch: ${branch:--}${sep}worktree: ${worktree}"
plan=""
if [ "$five_hour" != "-" ] || [ "$seven_day" != "-" ]; then
  plan="${sep}5h: $(usage "$five_hour")${sep}7d: $(usage "$seven_day")"
fi

printf '%s\n' "${model}${sep}effort: ${effort}${sep}context: $(usage "$context")${plan}"
