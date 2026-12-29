#!/bin/bash
# Tests of task-memory and install.sh, in temporary folders with a home of their own.
set -u

repo="$(cd "$(dirname "$0")/.." && pwd -P)"
# Without a folder of its own the run must not go on: cd "" stays here, and the trap removes $work.
made="$(mktemp -d)" && [ -n "$made" ] && [ -d "$made" ] || { echo "no temporary folder" >&2; exit 1; }
work="$(cd "$made" && pwd -P)" && [ -n "$work" ] || { echo "cannot enter $made" >&2; exit 1; }
trap 'rm -rf "${work:?}"' EXIT
# GIT_DIR and the like, of a hook for example, would lead git to another repository.
unset $(env | sed -n 's/^\(GIT_[A-Za-z0-9_]*\)=.*/\1/p')
unset XDG_DATA_HOME XDG_CONFIG_HOME TASK_MEMORY_ARCHIVE KNOWLEDGE CDPATH
export HOME="$work/home" GIT_CONFIG_GLOBAL="$work/gitconfig" GIT_CONFIG_NOSYSTEM=1
export GIT_CEILING_DIRECTORIES="$work" GIT_TERMINAL_PROMPT=0
mkdir -p "$HOME" || exit 1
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
for name in TASK.local.md .task; do
    ln -s "$work/nowhere" "$name"
    refused "a dangling $name" "is a link to nothing" task-memory init 'Task two'
    no_file "nothing behind the dangling $name" "$work/nowhere"
    rm "$name"
    no_file "no note next to the dangling $name" TASK.local.md
    no_file "no book next to the dangling $name" .task
done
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

# ---- the project and the release line

export HOME="$work/context"
mkdir -p "$HOME"
is "nothing outside git" "$(cd "$HOME" && task-memory context)" ""
cd "$work/two" || exit 1
is "a project without origin" "$(task-memory context)" "- Project: \`$project\`
- Branch: \`two\`"
origin_is() {
    git -C "$project" config remote.origin.url "$1"
    is "origin $1" "$(task-memory context | head -n 1)" "- Project: \`$2\`"
}
origin_is 'https://me:s3cret@GitHub.com/Example/shop.git' github.com/Example/shop
origin_is 'https://me:p@ss@github.com/Example/shop/?token=s3cret' github.com/Example/shop
origin_is 'ssh://git@github.com/Example/shop.git' github.com/Example/shop
origin_is 'git@example.com:/srv/shop.git' example.com/srv/shop
origin_is 'https://example.com:8443/shop.git' example.com:8443/shop
origin_is 'ssh://git@example.com:2222/shop.git#main' example.com:2222/shop
origin_is 'ssh://git@[::1]:2222/shop.git' '[::1]:2222/shop'
origin_is '[git@example.com:2222]:shop.git' example.com:2222/shop
origin_is 'git@[::1]:shop.git' '[::1]/shop'
origin_is 'git@example.com:shop.git?token=s3cret#main' example.com/shop
origin_is 'file://me:s3cret@example.com/shop.git?token=s3cret#main' example.com/shop
origin_is 'FILE://me:s3cret@example.com:8443/shop.git' example.com:8443/shop
origin_is "file://me:s3cret@localhost$work/remote.git?token=s3cret" "$work/remote.git"
origin_is "file://$work/remote.git#s3cret" "$work/remote.git"
origin_is "file://$work/remote.git" "$work/remote.git"
# Not clear where the password ends: the path of the repository instead.
origin_is 'https://me:s3/cret@example.com/shop.git' "$project"
origin_is 'https://me:s3?cret@example.com/shop.git' "$project"
origin_is 'https://me:123/secret@example.com/shop.git' "$project"
origin_is 'https://me:123/s3?cret@example.com/shop.git' "$project"
origin_is 'me:123/s3cret@example.com:shop.git' "$project"
origin_is 'me:123?s3cret@example.com:shop.git' "$project"
origin_is 'me:s3cret@example.com:shop.git' "$project"
origin_is 'ext::connect --token s3cret example.com/shop' "$project"
origin_is "$work/remote.git" "$work/remote.git"
origin_is "$work/me@home/remote.git" "$work/me@home/remote.git"
origin_is '../missing.git' "$project"
# The same relative origin in two places is two projects, and a worktree elsewhere does not change it.
for place in a b; do
    git init -q --bare "$work/$place/remote.git"
    git clone -q "$project" "$work/$place/clone"
    git -C "$work/$place/clone" config remote.origin.url ../remote.git
    is "a relative origin in $place" "$(cd "$work/$place/clone" && task-memory context | head -n 1)" \
        "- Project: \`$work/$place/remote.git\`"
done
git -C "$work/a/clone" worktree add -q -b far "$work/b/far"
is "a relative origin in a worktree elsewhere" "$(cd "$work/b/far" && task-memory context | head -n 1)" \
    "- Project: \`$work/a/remote.git\`"
origin_is 'git@github.com:Example/shop.git' github.com/Example/shop
git clone -q "$project" "$work/clone"
git -C "$work/clone" config remote.origin.url https://github.com/Example/shop
is "another clone is the same project" "$(cd "$work/clone" && task-memory context | head -n 1)" \
    "$(task-memory context | head -n 1)"

line() { task-memory context | sed -n 's/^- Release line: //p'; }
is "no line" "$(line)" ""
git config branch.two.wtReleaseLine main
is "main is no line in an ordinary project" "$(line)" ""
git config wt.linePattern '^release_([0-9]+(_[0-9]+)*)$'
is "also with a global pattern" "$(line)" ""
git config wt.linePattern '^(main|master|HEAD|release_[0-9]+)$'
is "main is not its own release branch" "$(line)" ""
is "nor as the current branch" "$(cd "$project" && line)" ""
git -C "$work/clone" config wt.linePattern '^(main|master|HEAD|release_[0-9]+)$'
is "nor on origin" "$(cd "$work/clone" && git switch -q main && line)" ""
git -C "$work/clone" update-ref refs/remotes/origin/release_2 HEAD
is "a release branch on origin counts" "$(cd "$work/clone" && line)" '`main`'
git branch release_2
is "main next to release branches" "$(line)" '`main`'
is "also as the current branch" "$(cd "$project" && line)" '`main`'
git config wt.linePattern '^release_([0-9]+(_[0-9]+)*)$'
git config branch.two.wtReleaseLine release_2
is "the line of a branch" "$(line)" '`release_2`'
git worktree add -q "$work/release" release_2
is "a checkout of the line" "$(cd "$work/release" && line)" '`release_2`'
git worktree add -q -b release_2_fix "$work/fix"
is "no guess from a task branch" "$(cd "$work/fix" && line)" ""
git worktree add -q --detach "$work/loose"
is "a detached HEAD" "$(cd "$work/loose" && task-memory context)" '- Project: `github.com/Example/shop`'
is "main itself" "$(cd "$project" && line)" ""

task-memory init 'Task two' "$(task-memory context)" >/dev/null
is "a manual init keeps the context" "$(grep -c 'github.com/Example/shop\|`two`\|`release_2`' TASK.local.md)" 3
is "and is blank" "$(task-memory state)" blank
log "$PWD" Something
hash="$(task-memory hash)"
printf 'repository  /elsewhere\nbranch      other\nclosed      2020-01-01\n' >source
has "a checkout with a file source is no archive" "$(task-memory context)" '- Branch: `two`'
rm source
task-memory close --undistilled >/dev/null
archive="$HOME/knowledge/.archive/project/$(date +%F)-two"
has "the archive names the origin" "$(cat "$archive/source")" "origin      github.com/Example/shop"
has "and the line" "$(cat "$archive/source")" "line        release_2"
# The archive is inside the repository of the collection, which is another project.
git init -q "$HOME/knowledge"
git config branch.two.wtReleaseLine release_3
cd "$archive" || exit 1
is "the context of an archive" "$(task-memory context)" '- Project: `github.com/Example/shop`
- Branch: `two`
- Release line: `release_2`'
is "the hash is the same in the archive" "$(task-memory hash)" "$hash"
grep -v '^origin\|^line\|^ref' source >old && mv old source
is "an older archive" "$(task-memory context)" "- Project: \`$project\`
- Branch: \`two\`"
rm source
is "a memory without a source" "$(task-memory context)" ""

cd "$work/fix" || exit 1
task-memory init Fix >/dev/null
log "$PWD" Something
task-memory close --undistilled >/dev/null
is "an unknown line is left out" \
    "$(grep -c '^line' "$HOME/knowledge/.archive/project/$(date +%F)-release_2_fix/source")" 0

# A branch can have the name none; a detached HEAD has no name.
git worktree add -q -b none "$work/none"
for tree in none loose; do
    cd "$work/$tree" || exit 1
    [ "$tree" = loose ] || git config branch.none.wtReleaseLine none
    task-memory init Name >/dev/null
    log "$PWD" Something
    before="$(task-memory context)"
    task-memory close "$tree" --undistilled >/dev/null
    is "the archive of $tree" \
        "$(cd "$HOME/knowledge/.archive/project/$(date +%F)-$tree" && task-memory context)" "$before"
done
has "the branch none" "$(cd "$work/none" && task-memory context)" '- Branch: `none`
- Release line: `none`'

# What the skills ask of lb: prefer a line and hide nothing.
mkdir "$work/book"
cd "$work/book" || exit 1
lb init >/dev/null
lb add --title 'Seat timeout' --text 'The seat timeout is ten minutes.' >/dev/null
lb add --title 'Seat timeout two' --text 'The seat timeout is five minutes.' --extra verified_on=release_2 >/dev/null
found="$(lb search 'seat timeout' --prefer-extra verified_on=release_2 --prefer-extra applies_to=release_2 --json \
    | jq -r '.. | .key? // empty' | awk '!seen[$0]++' | tr '\n' ' ')"
is "the line comes first and the rest stays" "$found" "d-0002 d-0001 "
# The command of recall: each line in turn comes first, so the order is not an accident.
lb add --title 'Seat timeout three' --text 'The seat timeout is seven minutes.' --extra applies_to=release_3 >/dev/null
preferred() {
    lb context --query 'seat timeout' --budget 1500 --prefer-extra "verified_on=$1" --prefer-extra "applies_to=$1" --json \
        | jq -r '.pieces[].key' | awk '!seen[$0]++'
}
is "context prefers verified_on" "$(preferred release_2 | head -n 1)" d-0002
is "context prefers applies_to" "$(preferred release_3 | head -n 1)" d-0003
is "context hides nothing" "$(preferred release_3 | sort | tr '\n' ' ')" "d-0001 d-0002 d-0003 "
is "also for an unknown line" "$(preferred release_9 | sort | tr '\n' ' ')" "d-0001 d-0002 d-0003 "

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

# The installer refuses a worktree, and the tests may run in one.
checkout="$work/checkout"
# Only what the installer links: no .git, task memory, ignored files or links.
for file in install.sh memory.md bin/task-memory bin/knowledge-sync \
    {prompts,skills}/{task,recall,distill,memory-review}; do
    case "$file" in prompts/*) file=$file.md ;; skills/*) file=$file/SKILL.md ;; esac
    [ -f "$repo/$file" ] && [ ! -L "$repo/$file" ] || { bad "$file is not a plain file"; continue; }
    mkdir -p "$(dirname "$checkout/$file")"
    cp -p "$repo/$file" "$checkout/$file"
done
export HOME="$work/new"
mkdir -p "$HOME/.claude"
echo "My rules" >"$HOME/.claude/CLAUDE.md"
cd "$work" || exit 1
refused "an unknown CLI" "Usage" "$checkout/install.sh" pi other
out="$("$checkout/install.sh" all 2>&1)" || bad "install all: $out"
for place in .local/bin/task-memory .local/bin/knowledge-sync .agents/skills/task/SKILL.md .agents/skills/recall/SKILL.md \
    .agents/skills/distill/SKILL.md .agents/skills/memory-review/SKILL.md .claude/skills/task/SKILL.md \
    .claude/rules/lorebookworm.md .codex/AGENTS.md .copilot/copilot-instructions.md \
    .pi/agent/AGENTS.md .pi/agent/prompts/distill.md knowledge/books/unsorted/lorebook.toml; do
    yes_file "installed" "$HOME/$place"
done
is "the rules of the user stay" "$(cat "$HOME/.claude/CLAUDE.md")" "My rules"
has "the empty collection" "$(lb -C "$HOME/knowledge" book)" "unsorted"
out="$("$checkout/install.sh" all 2>&1)" || bad "install again: $out"
case "$out" in *Linked* | *Conflict*) bad "the second run changes something: $out" ;; *) good ;; esac

export HOME="$work/mine"
mkdir -p "$HOME/.pi/agent" "$HOME/.codex" "$HOME/.agents/skills/task" "$HOME/knowledge"
echo "See ~/.agents/skills/task/SKILL.md" >"$HOME/.pi/agent/AGENTS.md"
echo "Other rules" >"$HOME/.codex/AGENTS.md"
out="$("$checkout/install.sh" pi codex 2>&1)" && bad "conflicts must give an error code"
has "rules with the skill are merged already" "$out" "Keeping existing memory instructions"
has "other rules are kept" "$out" "Conflict: kept $HOME/.codex/AGENTS.md"
has "a skill of the user is kept" "$out" "Conflict: kept $HOME/.agents/skills/task"
has "a folder that is no collection" "$out" "has no lorebook.toml"
is "nothing is written over" "$(cat "$HOME/.codex/AGENTS.md")" "Other rules"
yes_file "the rest is installed" "$HOME/.agents/skills/recall/SKILL.md"

mkdir "$work/old"
printf '#!/bin/sh\necho "lb 0.2.0+dk.4"\n[ "$1" != merge-config ]\n' >"$work/old/lb"
chmod +x "$work/old/lb"
refused "an old lb" "lacks merge-config and context --prefer-extra" env PATH="$work/old:$PATH" "$checkout/install.sh" pi
refused "old lb before sync" "install lb 0.2.0+dk.5" env KNOWLEDGE="$work/m1" PATH="$work/old:$PATH" knowledge-sync
printf '#!/bin/sh\necho "lb 0.2.1+dk.1"\n' >"$work/old/lb"
refused "an lb without preferences" "lb 0.2.1+dk.1, lacks context --prefer-extra: install" \
    env PATH="$work/old:$PATH" "$checkout/install.sh" pi
cp -R "$checkout" "$work/tree"
echo "gitdir: elsewhere" >"$work/tree/.git"
refused "a worktree" "is a worktree" "$work/tree/install.sh" pi

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
