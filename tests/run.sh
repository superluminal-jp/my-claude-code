#!/usr/bin/env bash
# Run every check of this repository. Writes only under $TMPDIR.
#
# Usage: bash tests/run.sh

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/harness-test.XXXXXX")"
trap 'rm -rf "$WORK_DIR"' EXIT

fail() {
  echo "FAIL $1" >&2
  exit 1
}

echo "== format of harness/"
python3 "$REPO_DIR/tests/check_harness.py"

echo "== the checker rejects a broken harness"
broken="$WORK_DIR/broken"
cp -R "$REPO_DIR/harness" "$broken"
mkdir -p "$broken/skills/broken-skill"
printf -- '---\nname: wrong-name\ndescription: Does a thing.\nmetadata:\n  x: y\n---\nbody\n' \
  >"$broken/skills/broken-skill/SKILL.md"
printf -- 'See `${CLAUDE_SKILL_DIR}/assets/missing.css`.\n' >>"$broken/skills/broken-skill/SKILL.md"
printf -- '---\nname: other\n---\n' >"$broken/agents/nameless.md"
printf -- '---\nglobs: "*.py"\n---\nbody\n' >"$broken/rules/bad.md"
printf -- '---\npaths: "*.py"\n---\n' >"$broken/rules/empty.md"
if out="$(python3 "$REPO_DIR/tests/check_harness.py" "$broken")"; then
  fail "the checker passed a broken skill, agent, and rule"
fi
for expected in "skills/broken-skill/SKILL.md: name 'wrong-name' differs from directory" \
  "skills/broken-skill/SKILL.md: front matter fields Claude Code ignores" \
  "skills/broken-skill/SKILL.md: description does not say when" \
  "skills/broken-skill/SKILL.md: points to assets/missing.css, which does not exist" \
  "agents/nameless.md: name 'other' differs from file name" \
  "agents/nameless.md: no description" \
  "rules/bad.md: front matter fields Claude Code ignores" \
  "rules/empty.md: empty body"; do
  grep -qF "$expected" <<<"$out" || fail "the checker did not report: $expected"
done

echo "== the checker holds CLAUDE.md and each rule to the documented size, and to no limit of its own"
big="$WORK_DIR/big"
cp -R "$REPO_DIR/harness" "$big"
python3 -c 'print("x" * 40000)' >>"$big/CLAUDE.md"
python3 -c 'print("x" * 40000)' >>"$big/rules/safety.md"
if out="$(python3 "$REPO_DIR/tests/check_harness.py" "$big")"; then
  fail "the checker passed a CLAUDE.md and a rule of 40,000 characters or more"
fi
for expected in "CLAUDE.md: " "rules/safety.md: "; do
  grep -F "$expected" <<<"$out" | grep -qF "characters, not under 40000" \
    || fail "the checker did not report the size of $expected"
done
# Under the documented size, a rule may be long: the limits this repository
# once set for itself (60 lines a rule, 16,000 bytes in all) are gone.
long="$WORK_DIR/long"
cp -R "$REPO_DIR/harness" "$long"
python3 -c 'print("\n".join(["- one more line"] * 100)); print("x" * 20000)' >>"$long/rules/safety.md"
python3 "$REPO_DIR/tests/check_harness.py" "$long" >/dev/null \
  || fail "the checker rejected a rule under the documented size"

echo "== an answer names the practices that decided its reasoning, and only those"
comm="$REPO_DIR/harness/rules/communication.md"
for phrase in "name the method and list its steps before starting" "which step it is on" \
  "end the answer with one line labelled Method" "never one matched to the reasoning afterwards" \
  "a standard that only set a format" "skipped, reordered, or replaced" "An answer that applied none has no Method line"; do
  grep -qF "$phrase" "$comm" || fail "rules/communication.md does not say: $phrase"
done
for removed in "**Premises**" "**Assumptions**" "three labelled lines" "three closing lines"; do
  if grep -qF "$removed" "$comm"; then
    fail "rules/communication.md still has: $removed"
  fi
done
reminder="$REPO_DIR/harness/plugins/writing-check/reminder.md"
grep -qF "a Method line" "$reminder" || fail "reminder.md does not mention the Method line"
if grep -qF "three labelled closing lines" "$reminder"; then
  fail "reminder.md still lists the three closing lines"
fi
if grep -qF "without comment" "$REPO_DIR/harness/rules/standards.md"; then
  fail "rules/standards.md still says to use a standard without comment"
fi

echo "== standards decide how an answer is thought out, not only how it is written"
for phrase in "how an answer is thought out as well as how it is written" "do not force one onto a question none fits" \
  "beyond those listed here, look up the international standards, best practices, and frameworks for the subject at hand" \
  "Kepner-Tregoe problem analysis" "Kepner-Tregoe decision analysis" "Analysis of Competing Hypotheses"; do
  grep -qF "$phrase" "$REPO_DIR/harness/rules/standards.md" || fail "rules/standards.md does not say: $phrase"
done

echo "== a standard or research finding that goes beyond the request is proposed, and the person decides"
for phrase in "Propose them as well, without being asked" \
  "a standard, best practice, framework, or widely accepted research finding" \
  "applying it would go beyond the request" "leave the decision to the person" \
  "Attribute to a standard or a study only what it says"; do
  grep -qF "$phrase" "$REPO_DIR/harness/rules/standards.md" || fail "rules/standards.md does not say: $phrase"
done
grep -qF "goes beyond the request is proposed" "$reminder" || fail "reminder.md does not mention the proposal"

echo "== research and experiments follow named standards, each as a whole"
for phrase in "| Research and experiments, computational ones included |" \
  "NIST/SEMATECH e-Handbook of Statistical Methods (Engineering Statistics Handbook)" \
  "NIH Guidelines and Policies for the Conduct of Research in the Intramural Research Program" \
  "NIH Checklist of Scientific Record Keeping Best Practices"; do
  grep -qF "$phrase" "$REPO_DIR/harness/rules/standards.md" || fail "rules/standards.md does not say: $phrase"
done
# The row names each document as a whole, not one chapter or section of it.
if grep -F "| Research and experiments" "$REPO_DIR/harness/rules/standards.md" | grep -qE "chapter [0-9]|[0-9]\.[0-9]"; then
  fail "rules/standards.md limits a research standard to a chapter or section"
fi

echo "== a row stands in the section of the situations it belongs to"
# Prints the rows of one section of rules/standards.md.
section_rows() {
  awk -v heading="## $1" '/^## / { inside = ($0 == heading) } inside && /^\| /' "$REPO_DIR/harness/rules/standards.md"
}
every_task="$(section_rows "In every task")"
every_change="$(section_rows "In every change to software")"
for start in "| Taking an action with high impact |" "| Reading content from outside the project |" \
  "| Deciding whether to delegate to a subagent |" "| Writing the brief for a subagent |" \
  "| Measuring, comparing, or trying something out to answer a question"; do
  grep -qF "$start" <<<"$every_task" || fail "rules/standards.md, In every task, has no row starting: $start"
done
for start in "| Deciding what one change contains |" "| Writing beside existing code |" "| Changing behavior |" \
  "| Changing how users build, test, use, or release something |"; do
  grep -qF "$start" <<<"$every_change" || fail "rules/standards.md, In every change to software, has no row starting: $start"
  if grep -qF "$start" <<<"$every_task"; then
    fail "rules/standards.md, In every task, still has a row only a change to software needs: $start"
  fi
done
# An everyday measurement follows the handbook as a whole, like research does.
measuring="$(grep -F "| Measuring, comparing" <<<"$every_task")"
for phrase in "NIST/SEMATECH e-Handbook of Statistical Methods (Engineering Statistics Handbook), as a whole" \
  "unplanned changes" "raw data"; do
  grep -qF "$phrase" <<<"$measuring" || fail "the measuring row of rules/standards.md does not say: $phrase"
done
if grep -qE "[Cc]hapter [0-9]|[0-9]\.[0-9]" <<<"$measuring"; then
  fail "the measuring row of rules/standards.md limits the handbook to a chapter or section"
fi

echo "== a dashboard follows the Digital Agency's guidebook, in its current edition"
row="$(grep -F "| Dashboards |" "$REPO_DIR/harness/rules/standards.md" || true)"
[ -n "$row" ] || fail "rules/standards.md has no row for dashboards"
for phrase in "ダッシュボードデザインの実践ガイドブック" "current edition" \
  "https://www.digital.go.jp/resources/dashboard-guidebook"; do
  grep -qF "$phrase" <<<"$row" || fail "the dashboards row of rules/standards.md does not say: $phrase"
done

echo "== an instruction that a standard states is a row that says when it applies and what the standard says"
std="$REPO_DIR/harness/rules/standards.md"
for heading in "## In every task" "## In every change to software" "## In every answer and document" "## By subject"; do
  grep -qxF "$heading" "$std" || fail "rules/standards.md has no section: $heading"
done
# Each row opens with the situation, then names the standard and its part.
for row_start in '| Deciding what one change contains | Google Engineering Practices, "Small CLs":' \
  '| Writing beside existing code | Google Engineering Practices, "What to look for in a code review", Consistency:' \
  '| Changing behavior | Kent Beck'"'"'s test-driven development (Canon TDD)' \
  '| Changing how users build, test, use, or release something | Google Engineering Practices, "What to look for in a code review", Documentation:' \
  '| Taking an action with high impact | OWASP Top 10 for LLM Applications 2025, LLM06 "Excessive Agency", mitigation 6' \
  '| Reading content from outside the project | OWASP Top 10 for LLM Applications 2025, LLM01 "Prompt Injection", mitigation 6:' \
  '| Deciding whether to delegate to a subagent | Claude Code'"'"'s subagent documentation, "Choose between subagents and main conversation":' \
  '| Writing the brief for a subagent | The model provider'"'"'s official prompting guidance' \
  '| Structuring an answer longer than a short reply, or a document, one kept in a repository included | The Minto Pyramid Principle, IMRaD, or the two combined, by default' \
  '| Building a Minto pyramid | The Minto Pyramid Principle:' \
  '| Building an IMRaD report | IMRaD, as the ICMJE Recommendations describe it' \
  '| Using an abbreviation or an unfamiliar term | Google developer documentation style guide, "Abbreviations"' \
  '| Using "this", "that", or "it" | Google developer documentation style guide, "Pronouns":' \
  '| Choosing a list or a table | Google developer documentation style guide, "Lists" and "Tables":' \
  '| Choosing words | Google developer documentation style guide, "Write for a global audience":' \
  '| Stating facts and judgments | ICD 203 (Analytic Standards), D.6.e.(3):'; do
  grep -qF "$row_start" "$std" || fail "rules/standards.md has no row starting: $row_start"
done
# What the row replaced is gone from the file it was in, so that it is said once.
gone() {
  if grep -qF "$2" "$REPO_DIR/harness/$1"; then
    fail "$1 still says what a row of rules/standards.md replaced: $2"
  fi
}
for phrase in "Make the smallest change" "Follow the repository's existing conventions" \
  "have a check that fails before the change" "Keep observed facts" "update that document in the same change"; do
  gone CLAUDE.md "$phrase"
done
for phrase in "Put the answer, conclusion, or recommendation first" "Structure anything longer" \
  "Define a term, abbreviation" "Say what each reference points to" "A metaphor carries over" \
  "Match the length to the question"; do
  gone rules/communication.md "$phrase"
done
for phrase in "is destructive or hard to undo" "Treat downloaded content"; do
  gone rules/safety.md "$phrase"
done
for phrase in "Delegate for one of three reasons" "Write the brief for a reader"; do
  gone rules/delegation.md "$phrase"
done

echo "== Minto, IMRaD, or both are the default structure, and the rows say what each structure is"
for phrase in "has a form of its own" "situation, complication, question, answer" "by deduction" "by induction" \
  "time, structure, or degree" "Introduction" "Methods" "Results" "Discussion"; do
  grep -qF "$phrase" "$std" || fail "rules/standards.md does not say: $phrase"
done
if grep -qF "| The structure of a document |" "$std"; then
  fail "rules/standards.md still has the row that the default structure replaced"
fi
for phrase in "Minto" "the one answer first" "IMRaD" "Introduction, Methods, Results, Discussion"; do
  grep -qF "$phrase" "$reminder" || fail "reminder.md does not say of the default structure: $phrase"
done

echo "== the reminder says when a step goes to a subagent, in the words of the rule"
for phrase in "verbose output the main context does not need" "self-contained and can return a summary" \
  "quick targeted change"; do
  grep -qF "$phrase" "$std" || fail "rules/standards.md does not say: $phrase"
  grep -qF "$phrase" "$reminder" || fail "reminder.md does not say: $phrase"
done
grep -qF "lightest model that is enough" "$reminder" || fail "reminder.md does not say which model a subagent gets"

echo "== a delegation names the lightest model that is enough for it"
del="$REPO_DIR/harness/rules/delegation.md"
for phrase in "Choose the model for each delegation" "the lightest model that is enough" \
  '`haiku`' '`sonnet`' '"Choose a model"'; do
  grep -qF "$phrase" "$del" || fail "rules/delegation.md does not say: $phrase"
done
if grep -qF "a cheaper model for mechanical work" "$del"; then
  fail "rules/delegation.md still leaves the choice of model to one vague clause"
fi

echo "== the writing-check plugin"
python3 "$REPO_DIR/tests/test_writing_check.py" 2>&1 | grep -v "^$"

echo "== the create-presentation skill"
skill="$REPO_DIR/harness/skills/create-presentation"
dads="$skill/assets/dads"
# The DADS files in the skill are a copy of one tagged release, as
# scripts/vendor-dads.sh writes them; SHA256SUMS catches a hand edit.
[ -f "$dads/LICENSE" ] || fail "the skill does not carry the DADS license"
[ -f "$dads/global.css" ] || fail "the skill does not carry DADS global.css"
python3 - "$dads" <<'PY' || fail "assets/dads differs from its SHA256SUMS; run scripts/vendor-dads.sh"
import hashlib, sys
from pathlib import Path

root = Path(sys.argv[1])
listed = {}
for line in (root / "SHA256SUMS").read_text(encoding="utf-8").splitlines():
    digest, name = line.split("  ", 1)
    listed[name] = digest
present = {
    p.relative_to(root).as_posix()
    for p in root.rglob("*")
    if p.is_file() and p.name not in ("SHA256SUMS", "SOURCE")
}
bad = [n for n in sorted(present | set(listed))
       if n not in listed or n not in present
       or hashlib.sha256((root / n).read_bytes()).hexdigest() != listed[n]]
for name in bad:
    print(f"  {name}", file=sys.stderr)
sys.exit(1 if bad else 0)
PY
bash -n "$skill/scripts/copy-dads.sh" || fail "scripts/copy-dads.sh has a syntax error"
# presentation/ is this repository's own use of the skill, so its base is the
# copy the skill makes; the skill's assets are the source.
for rel in deck.css deck.js slide.css slide.js page.css; do
  cmp -s "$skill/assets/base/$rel" "$REPO_DIR/presentation/base/$rel" \
    || fail "presentation/base/$rel differs from the skill's assets/base/$rel"
done
# Copy the templates into a project the way the skill does, and see that every
# file they link resolves, that the license comes along, and that a component
# no template uses is not copied.
project="$WORK_DIR/project/presentation"
mkdir -p "$project"
cp -R "$skill/assets/base" "$project/base"
cp "$skill/assets/templates/slides.html" "$skill/assets/templates/page.html" "$project/"
bash "$skill/scripts/copy-dads.sh" "$project" >/dev/null || fail "copy-dads.sh failed on the templates"
[ -f "$project/dads/LICENSE" ] || fail "copy-dads.sh did not copy the DADS license"
[ ! -e "$project/dads/components/tab" ] || fail "copy-dads.sh copied a component no file uses"
for html in "$project"/*.html "$REPO_DIR"/presentation/*.html; do
  dir="$(dirname "$html")"
  for ref in $(grep -oE '(dads|base)/[A-Za-z0-9/_.-]+\.(css|js)' "$html" | sort -u); do
    [ -f "$dir/$ref" ] || fail "$(basename "$html") links $ref, which is not there"
  done
done
grep -q 'design-system-example-components-html' "$project"/*.html "$REPO_DIR"/presentation/*.html \
  && fail "an HTML file still links the DADS clone"

echo "== install.sh"
target="$WORK_DIR/claude"
mkdir -p "$target/skills/stale-skill" "$target/commands" "$target/rules" "$target/agents"
echo stale >"$target/skills/stale-skill/SKILL.md"
echo keep >"$target/commands/own-command.md"
echo keep >"$target/settings.json"
echo stale >"$target/rules/stale.md"
echo stale >"$target/agents/stale.md"
# The Claude desktop app keeps the skills it syncs from claude.ai in
# skills/synced/; it is the app's, so every install carries it over as it is.
mkdir -p "$target/skills/synced/account/app-skill"
echo app >"$target/skills/synced/account/app-skill/SKILL.md"
touch "$target/skills/synced/.bucket-account"
synced_ok() {
  [ "$(cat "$target/skills/synced/account/app-skill/SKILL.md" 2>/dev/null)" = app ] \
    && [ -e "$target/skills/synced/.bucket-account" ]
}
# Install from a copy of the source that carries files which are not
# configuration, to see that they are left out.
mkdir "$WORK_DIR/repo"
# The path as install.sh will name it: on macOS $TMPDIR ends in a slash, and
# install.sh prints its own directory as `pwd` gives it, with single slashes.
source_repo="$(cd "$WORK_DIR/repo" && pwd)"
cp "$REPO_DIR/install.sh" "$source_repo/install.sh"
cp -R "$REPO_DIR/harness" "$source_repo/harness"
touch "$source_repo/harness/rules/.DS_Store"
mkdir -p "$source_repo/harness/agents/.claude/.cc-writes"
install_out="$(CLAUDE_CONFIG_DIR="$target" bash "$source_repo/install.sh")"
# The plugin is not copied, so the install says how to enable it, with the
# path of the checkout it was run from.
for expected in "claude plugin marketplace add \"$source_repo\"" \
  "claude plugin install writing-check@local-harness --scope user"; do
  grep -qF "$expected" <<<"$install_out" || fail "install.sh did not print: $expected"
done
[ -z "$(find "$target/rules" "$target/agents" "$target/skills" -name .DS_Store -o -name .claude)" ] \
  || fail "Finder metadata or a .claude marker directory was installed"
[ -z "$(find "$target" -maxdepth 1 -name '.install-new.*')" ] || fail "a staging directory was left behind"

for rel in CLAUDE.md rules agents skills; do
  src="$REPO_DIR/harness/$rel"
  if [ -d "$src" ]; then
    diff -r -x .DS_Store -x .claude -x synced "$src" "$target/$rel" >/dev/null \
      || fail "$rel in the target differs from harness/$rel"
  else
    cmp -s "$src" "$target/$rel" || fail "$rel in the target differs from harness/$rel"
  fi
done
[ ! -e "$target/rules/stale.md" ] || fail "a rule removed from harness/ survived the install"
[ ! -e "$target/agents/stale.md" ] || fail "an agent removed from harness/ survived the install"
[ ! -e "$target/skills/stale-skill" ] || fail "a skill removed from harness/ survived the install"
synced_ok || fail "the app's skills/synced/ did not survive the install"
# The check script of the skill is run by path, so it has to stay readable.
[ -r "$target/skills/create-presentation/scripts/check.cjs" ] || fail "the skill's script was not installed"
[ "$(cat "$target/commands/own-command.md")" = keep ] || fail "commands/ was touched"
[ "$(cat "$target/settings.json")" = keep ] || fail "settings.json was touched"
# ~/.claude/plugins/ is where Claude Code keeps its own record of installed
# plugins, so the plugin under harness/plugins/ is not copied there.
[ ! -e "$target/plugins" ] || fail "plugins/ was created in the target"

CLAUDE_CONFIG_DIR="$target" bash "$REPO_DIR/install.sh" >/dev/null \
  || fail "a second install run failed"
synced_ok || fail "the app's skills/synced/ did not survive a second install"

echo "== a failed install leaves the installed files as they were"
failing="$WORK_DIR/failing-repo"
mkdir -p "$failing/harness/rules" "$failing/harness/agents" "$failing/harness/skills"
cp "$REPO_DIR/install.sh" "$failing/install.sh"
echo new >"$failing/harness/CLAUDE.md"
echo new >"$failing/harness/rules/unreadable.md"
chmod 000 "$failing/harness/rules/unreadable.md"
if CLAUDE_CONFIG_DIR="$target" bash "$failing/install.sh" >/dev/null 2>&1; then
  chmod 644 "$failing/harness/rules/unreadable.md"
  fail "install.sh succeeded although a source file could not be copied"
fi
chmod 644 "$failing/harness/rules/unreadable.md"
cmp -s "$REPO_DIR/harness/CLAUDE.md" "$target/CLAUDE.md" || fail "a failed install changed CLAUDE.md"
[ -f "$target/rules/standards.md" ] || fail "a failed install removed the installed rules"
[ -z "$(find "$target" -maxdepth 1 -name '.install-new.*')" ] || fail "a failed install left its staging directory"
synced_ok || fail "a failed install changed the app's skills/synced/"
# A skill of the harness named synced would land in the app's directory.
collide="$WORK_DIR/collide-repo"
mkdir -p "$collide/harness/rules" "$collide/harness/agents" "$collide/harness/skills/synced"
cp "$REPO_DIR/install.sh" "$collide/install.sh"
echo new >"$collide/harness/CLAUDE.md"
if CLAUDE_CONFIG_DIR="$target" bash "$collide/install.sh" >/dev/null 2>&1; then
  fail "install.sh accepted a harness skill named synced"
fi
synced_ok || fail "a harness skill named synced changed the app's skills/synced/"
cmp -s "$REPO_DIR/harness/CLAUDE.md" "$target/CLAUDE.md" || fail "a refused install changed CLAUDE.md"

echo "All checks passed."
