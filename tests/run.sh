#!/bin/bash
# Tests of task-memory and install.sh, in temporary folders with a home of their own.
set -u

repo="$(cd "$(dirname "$0")/.." && pwd -P)"
work="$(cd "$(mktemp -d)" && pwd -P)"
trap 'rm -rf "$work"' EXIT
export HOME="$work/home" GIT_CONFIG_GLOBAL="$work/gitconfig" GIT_CONFIG_NOSYSTEM=1
unset XDG_DATA_HOME XDG_CONFIG_HOME TASK_MEMORY_ARCHIVE
mkdir -p "$HOME"
git config --global user.name Test
git config --global user.email test@example.com
git config --global init.defaultBranch main
export PATH="$repo/bin:$PATH"

pass=0
fail=0
good() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL $1"; }
is() { if [ "$2" = "$3" ]; then good; else bad "$1: got «$2», expected «$3»"; fi; }
has() { case "$2" in *"$3"*) good ;; *) bad "$1: «$3» is not in «$2»" ;; esac; }
yes_file() { if [ -e "$2" ]; then good; else bad "$1: no $2"; fi; }
no_file() { if [ -e "$2" ] || [ -L "$2" ]; then bad "$1: $2 is there"; else good; fi; }
# refused <name> <text of the error> <command>...
refused() {
    local name=$1 text=$2 out
    shift 2
    if out="$("$@" 2>&1)"; then bad "$name: it was not refused"; else has "$name" "$out" "$text"; fi
}
log() { lb -C "$1/.task" add --kind log --title "$2" --text "$2." >/dev/null; }

# ---- task-memory

project="$work/project"
git init -q "$project"
git -C "$project" commit -q --allow-empty -m first
git -C "$project" worktree add -q -b one "$work/one"
git -C "$project" worktree add -q -b two "$work/two"

cd "$work/one" || exit 1
is "no memory yet" "$(task-memory state)" none
has "status without a memory" "$(task-memory status)" "no task memory"
refused "a memory needs a title" "needs the title" task-memory init
task-memory init 'Task one' 'Branch `one`, base `main`.' >/dev/null
is "a new memory is blank" "$(task-memory state)" blank
has "status of a blank one" "$(task-memory status)" "nothing to distill yet"
has "the text is in its section" "$(grep -A 2 '^## Identifiers' TASK.local.md)" 'Branch `one`, base `main`.'
is "git does not see it" "$(git status --porcelain)" ""
refused "a second init" "nothing was changed" task-memory init Again
lb -C .task list >/dev/null
is "reading changes nothing" "$(task-memory state)" blank

log "$work/one" Found
is "something is written" "$(task-memory state)" no
refused "close asks for distill" "not distilled (no)" task-memory close
refused "the mark needs a hash" "needs the hash" task-memory distilled
refused "a wrong hash" "is not a hash" task-memory distilled abc
hash="$(task-memory hash)"
has "the mark" "$(task-memory distilled "$hash")" "distilled  yes"
lb -C .task show log-0001 >/dev/null
is "reading keeps the mark" "$(task-memory state)" yes
echo more >>TASK.local.md
is "the note was changed" "$(task-memory state)" changed
hash="$(task-memory hash)"
log "$work/one" "Written during the pass"
has "a change during the pass is seen" "$(task-memory distilled "$hash")" "changed"
is "and stays seen" "$(task-memory state)" changed
mkdir deep
is "from a folder below" "$(cd deep && task-memory state)" changed

cd "$work/two" || exit 1
is "another worktree has its own" "$(task-memory state)" none
task-memory init 'Task two' >/dev/null
is "one blank line without a text" "$(grep -A 2 '^## Identifiers' TASK.local.md | tail -n 1)" \
    "## Changed but not committed or not pushed"
has "a blank memory is only removed" "$(task-memory close)" "removed"
no_file "its note is gone" TASK.local.md
no_file "its book is gone" .task
no_file "it is not archived" "$HOME/knowledge/.archive"
echo "# Mine" >TASK.local.md
task-memory init 'Task two' >/dev/null
is "an own note is kept" "$(cat TASK.local.md)" "# Mine"
is "and is not blank" "$(task-memory state)" no

cd "$work/one" || exit 1
task-memory distilled "$(task-memory hash)" >/dev/null
task-memory close >/dev/null
archive="$HOME/knowledge/.archive/project/$(date +%F)"
yes_file "the archive" "$archive-one/.task/lorebook.toml"
has "where it was" "$(cat "$archive-one/source")" "branch      one"
no_file "the note moved" TASK.local.md
is "nothing is pending" "$(task-memory pending)" ""
cd "$work/two" || exit 1
task-memory close --undistilled >/dev/null
is "one is pending" "$(task-memory pending)" "$archive-two (no)"
cd "$archive-two" || exit 1
task-memory distilled "$(task-memory hash)" >/dev/null
is "an archive can be marked" "$(task-memory pending)" ""
refused "an archive is closed already" "in the archive already" task-memory close

git clone -q --bare "$project" "$work/bare/.bare"
git -C "$work/bare/.bare" worktree add -q -b three "$work/bare/three"
cd "$work/bare/three" || exit 1
task-memory init Three >/dev/null
log "$PWD" Something
task-memory close --undistilled >/dev/null
yes_file "the project of a bare layout" "$HOME/knowledge/.archive/bare/$(date +%F)-three/TASK.local.md"

# ---- knowledge-sync

export HOME="$work/sync"
mkdir -p "$HOME"
git init -q --bare "$work/remote.git"
machine() { export KNOWLEDGE="$work/$1"; cd "$KNOWLEDGE" || exit 1; }
save() { git add -A && git commit -q -m "$1"; }
mkdir "$work/m1"
machine m1
refused "no collection" "has no lorebook.toml" knowledge-sync
git init -q
lb init >/dev/null
lb book new shared --about Shared >/dev/null
lb -C books/shared add --title First --text 'The first one.' >/dev/null
refused "no remote" "has no remote origin" knowledge-sync
git remote add origin "$work/remote.git"
refused "not committed" "not committed" knowledge-sync
save start
has "the first push" "$(knowledge-sync)" "pushed to origin/main"
has "nothing to do" "$(knowledge-sync)" "0 commits to take, 0 to give"
git clone -q "$work/remote.git" "$work/m2"

machine m1
lb -C books/shared add --title 'From one' --text 'Alpha says it.' >/dev/null
lb book new one --about One >/dev/null
lb -C books/one add --title 'Only here' --text 'A record of a new book.' >/dev/null
save one
knowledge-sync >/dev/null || bad "machine one"
machine m2
lb -C books/shared add --title 'From two' --text 'Beta wants another thing.' >/dev/null
lb -C books/shared add --title 'Two again' --text 'It follows from d-0002.' --why d-0002 >/dev/null
lb book new two --about Two >/dev/null
save two
has "a dry run" "$(knowledge-sync -n)" "< "
is "changes nothing" "$(git log -1 --format=%s)" two
out="$(knowledge-sync 2>&1)" || bad "machine two: $out"
has "our record moves" "$out" "d-0002 → d-0004"
is "the other keeps its number" "$(lb show shared:d-0002 --json | jq -r .record.title)" "From one"
is "links follow" "$(lb show shared:d-0003 --json | jq -r '.record.why[0]')" d-0004
is "both new books are there" "$(lb book --json | jq -r 'map(.name) | sort | join(" ")')" "one shared two"
machine m1
knowledge-sync >/dev/null || bad "back on machine one"
is "both machines are in step" "$(git rev-parse HEAD)" "$(git -C "$work/m2" rev-parse HEAD)"

edit_first() {
    lb -C books/shared edit d-0001 --base "$(lb show shared:d-0001 --json | jq -r .record.version)" --text "$1" >/dev/null
    save "$1"
}
edit_first 'One says this.'
knowledge-sync >/dev/null || bad "an edit"
machine m2
edit_first 'Two says that.'
refused "one record changed twice" "books/shared/.lorebook/decisions/d-0001.md" knowledge-sync
is "it is as before" "$(git status --porcelain)$(git log -1 --format=%s)" 'Two says that.'
git reset -q --hard origin/main
knowledge-sync >/dev/null || bad "in step again"
lb book new twin --about 'Made here' >/dev/null
save 'twin of two'
machine m1
lb book new twin --about 'Made there' >/dev/null
save 'twin of one'
knowledge-sync >/dev/null || bad "the first twin"
machine m2
refused "two books with one name" "books/twin/lorebook.toml" knowledge-sync
is "conflict aborted" "$(git status --porcelain)" ""

# Only the configured books count. Check one outside books/ before publishing it.
machine m1
before="$(git rev-parse HEAD)"
printf '\n[[include]]\nname = "other"\npath = "notes/other"\n' >>lorebook.toml
save missing
refused "missing include" "missing, not checked" knowledge-sync
is "no push without the book" "$(git --git-dir="$work/remote.git" rev-parse main)" "$before"
mkdir -p notes/other
printf 'invalid = true\n' >notes/other/lorebook.toml
save broken
refused "broken include" "book other (notes/other)" knowledge-sync
is "no push with a broken book" "$(git --git-dir="$work/remote.git" rev-parse main)" "$before"
rm notes/other/lorebook.toml
lb -C notes/other init >/dev/null
mkdir -p books/unlisted
printf 'invalid = true\n' >books/unlisted/lorebook.toml
save fixed
has "unlisted folder ignored" "$(knowledge-sync)" "pushed to origin/main"
unset KNOWLEDGE

# ---- install.sh

export HOME="$work/new"
mkdir -p "$HOME/.claude"
echo "My rules" >"$HOME/.claude/CLAUDE.md"
cd "$work" || exit 1
refused "an unknown CLI" "Usage" "$repo/install.sh" pi other
out="$("$repo/install.sh" all 2>&1)" || bad "install all: $out"
for place in .local/bin/task-memory .local/bin/knowledge-sync .agents/skills/task/SKILL.md .agents/skills/recall/SKILL.md \
    .agents/skills/distill/SKILL.md .agents/skills/memory-review/SKILL.md .claude/skills/task/SKILL.md \
    .claude/rules/lorebook-keeper.md .codex/AGENTS.md .copilot/copilot-instructions.md \
    .pi/agent/AGENTS.md .pi/agent/prompts/distill.md knowledge/books/unsorted/lorebook.toml; do
    yes_file "installed" "$HOME/$place"
done
is "the rules of the user stay" "$(cat "$HOME/.claude/CLAUDE.md")" "My rules"
has "the empty collection" "$(lb -C "$HOME/knowledge" book)" "unsorted"
out="$("$repo/install.sh" all 2>&1)" || bad "install again: $out"
case "$out" in *Linked* | *Conflict*) bad "the second run changes something: $out" ;; *) good ;; esac

export HOME="$work/mine"
mkdir -p "$HOME/.pi/agent" "$HOME/.codex" "$HOME/.agents/skills/task" "$HOME/knowledge"
echo "See ~/.agents/skills/task/SKILL.md" >"$HOME/.pi/agent/AGENTS.md"
echo "Other rules" >"$HOME/.codex/AGENTS.md"
out="$("$repo/install.sh" pi codex 2>&1)" && bad "conflicts must give an error code"
has "rules with the skill are merged already" "$out" "Keeping existing memory instructions"
has "other rules are kept" "$out" "Conflict: kept $HOME/.codex/AGENTS.md"
has "a skill of the user is kept" "$out" "Conflict: kept $HOME/.agents/skills/task"
has "a folder that is no collection" "$out" "has no lorebook.toml"
is "nothing is written over" "$(cat "$HOME/.codex/AGENTS.md")" "Other rules"
yes_file "the rest is installed" "$HOME/.agents/skills/recall/SKILL.md"

mkdir "$work/old"
printf '#!/bin/sh\necho "lb 0.2.0+dk.4"\n[ "$1" != merge-config ]\n' >"$work/old/lb"
chmod +x "$work/old/lb"
refused "an old lb" "lacks collection commands" env PATH="$work/old:$PATH" "$repo/install.sh" pi
refused "old lb before sync" "install lb 0.2.0+dk.5" env KNOWLEDGE="$work/m1" PATH="$work/old:$PATH" knowledge-sync
cp -R "$repo" "$work/tree"
rm -rf "$work/tree/.git"
echo "gitdir: elsewhere" >"$work/tree/.git"
refused "a worktree" "is a worktree" "$work/tree/install.sh" pi

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
