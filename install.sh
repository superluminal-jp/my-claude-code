#!/usr/bin/env bash
# Copy the managed configuration in harness/ into ~/.claude/.
#
# Managed paths: CLAUDE.md, rules/, agents/, skills/. Each is replaced so
# that it matches harness/ exactly; a rule, agent, or skill removed here is
# removed there, and so is a skill placed in ~/.claude/skills/ some other way.
# The one exception is skills/synced/, where the Claude desktop app keeps the
# skills it syncs from claude.ai: it belongs to the app and is carried over
# as it is. Everything else under ~/.claude/ (settings.json, commands/,
# plugins, projects, ...) is left untouched.
#
# harness/plugins/ is not copied: ~/.claude/plugins/ holds Claude Code's own
# record of installed plugins. Claude Code reads the plugin in place once it
# is installed with `claude plugin install`; see README.md.
#
# harness/statusline.sh is not copied either: it is a reference, and a machine
# may have a status line of its own; see README.md.
#
# Usage: bash install.sh
# Set CLAUDE_CONFIG_DIR to install somewhere other than ~/.claude.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_DIR="$SCRIPT_DIR/harness"
TARGET_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
MANAGED_PATHS=(CLAUDE.md rules agents skills)

for rel in "${MANAGED_PATHS[@]}"; do
  if [ ! -e "$SOURCE_DIR/$rel" ]; then
    echo "Missing source: $SOURCE_DIR/$rel" >&2
    exit 1
  fi
done
if [ -e "$SOURCE_DIR/skills/synced" ]; then
  echo "harness/skills/synced would take the place of the app's synced skills; rename it" >&2
  exit 1
fi

mkdir -p "$TARGET_DIR"

# Build the new copy beside the target first, so that a copy that fails
# leaves the installed files as they were.
stage_dir="$(mktemp -d "$TARGET_DIR/.install-new.XXXXXX")"
trap 'rm -rf "$stage_dir"' EXIT
for rel in "${MANAGED_PATHS[@]}"; do
  cp -R "$SOURCE_DIR/$rel" "$stage_dir/$rel"
done
# Drop what is not configuration: Finder metadata, and the marker directories
# Claude Code leaves in a directory it has worked in.
find "$stage_dir" -name .DS_Store -delete
find "$stage_dir" -type d -name .claude -prune -exec rm -rf {} +
# The app's synced skills go into the new copy as they are, after the clean-up
# above. A copy, not a move: until the swap below, the installed one stays.
if [ -d "$TARGET_DIR/skills/synced" ]; then
  cp -Rp "$TARGET_DIR/skills/synced" "$stage_dir/skills/synced"
fi

for rel in "${MANAGED_PATHS[@]}"; do
  rm -rf "${TARGET_DIR:?}/$rel"
  mv "$stage_dir/$rel" "$TARGET_DIR/$rel"
done

echo "Installed ${MANAGED_PATHS[*]} from $SOURCE_DIR to $TARGET_DIR"

# The plugin is read in place from this checkout, so it is enabled with
# Claude Code's own commands, once; an edit to it needs no second run.
cat <<EOF

The writing-check plugin (harness/plugins/writing-check) is not copied.
To enable it in every project, run these two commands once:

  claude plugin marketplace add "$SCRIPT_DIR"
  claude plugin install writing-check@local-harness --scope user
EOF
