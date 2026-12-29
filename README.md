# lorebookworm

Personal memory for coding agents: Pi, Claude Code, Codex CLI and GitHub Copilot CLI
share the memory of a task and a collection of durable knowledge. The memory itself is
kept by [the Dimentium fork of Lorebook](https://github.com/Dimentium/lorebook) (`lb`);
this repository holds the skills, the shared rules, two scripts and the installer.

| Where | What |
| --- | --- |
| `TASK.local.md` at the root of a worktree | the state of the task now, read at the start of every session |
| `.task/` next to it | a temporary Lorebook: the journal and the decisions of the task |
| `lorebook.toml` at the worktree root | optional project Lorebook, read in place under the project's rules |
| `~/knowledge/books/*` | durable personal knowledge, one book for each subject or project |
| `~/knowledge/.archive/` | the memory of closed tasks, local to the machine |

The knowledge is not in this repository. Each collection is a Git repository of its own.

## Install

Requires Bash, Git, `shasum` or `sha256sum`, and `lb` 0.2.1+dk.2 or newer. Install `lb`
with [mise](https://mise.jdx.dev) or with Cargo:

```sh
mise use -g --pin github:Dimentium/lorebook@0.2.1+dk.2
# or
cargo install --locked --git https://github.com/Dimentium/lorebook --tag v0.2.1+dk.2 --root ~/.local lorebook
```

The shell that the CLI uses needs a `PATH` that stays the same after an update:
`~/.local/bin` for the scripts and for `lb` from Cargo, and the shims of mise
(`~/.local/share/mise/shims` by default) for `lb` from mise. Do not add the folder of one
version. Keep one `lb`: `command -v lb` shows which one is used, and an older copy earlier
in the `PATH` hides the new one. The installer checks that `lb` has the needed commands.

Then select one or more CLIs, from the main checkout of this repository:

```sh
./install.sh pi claude codex copilot  # or ./install.sh all
```

The installer links `task-memory` and `knowledge-sync` into `~/.local/bin`, the four skills into
`~/.agents/skills`, and for each CLI the shared [memory rules](memory.md):

| CLI | Rules | Also | Example |
| --- | --- | --- | --- |
| Pi | `~/.pi/agent/AGENTS.md` | `~/.pi/agent/prompts` | `/task` |
| Claude Code | `~/.claude/rules/lorebookworm.md` | `~/.claude/skills` | `/task` |
| Codex CLI | `~/.codex/AGENTS.md` | | `$task` |
| GitHub Copilot CLI | `~/.copilot/copilot-instructions.md` | | `/task` |

It leaves existing files alone and reports conflicts with a nonzero exit code. For an
existing rules file, merge `memory.md` by hand; if it names the task skill already, the
installer assumes that this is done. Without `~/knowledge` it makes an empty collection
with the book `unsorted`. It does not install the CLIs or change their permissions.
Restart the CLI after the installation. After `git pull`, run the installer again to add
new links; changes of existing files are live at once.

Claude Code also has a memory of its own. To use only this one, turn it off with
`"autoMemoryEnabled": false` in `~/.claude/settings.json`.

## Use

- `task` resumes the current worktree's `TASK.local.md` and `.task/`. Create
  them only on request or with approval. Close the task before removing a worktree.
- `recall` searches the current task, the project Lorebook if present and the personal
  collection. A key such as `d-0001` can mean a different thing in each source.
- `distill` saves durable findings on request, each in the book it belongs to, and
  commits only that run's changes in `~/knowledge`. No push. Sandboxed CLIs may ask for
  write access there. An argument may be a focus, the name of a task in another worktree,
  a file, a folder, `.lorebook`, `pending` or `all`.
  `/distill all` imports old notes for **this project only** in one pass. To enable it, name a trusted,
  read-only `/distill all` inventory command in your global agent instructions. Run from the worktree root,
  it must print a JSON array of absolute paths to this project's notes. Without that setting the skill stops.
  It never scans all projects or includes the current conversation. Use `./all` for a path named `all`.
- `memory-review` proposes changes and waits for approval. Without an argument it looks
  at the book of the project and at `unsorted`.

For a read-only smoke test, run `/recall task memory` (`$recall task memory`
in Codex) in a new session. Check `lb --version` in the CLI's shell if it fails.

## Projects with their own Lorebook

From any directory in the worktree:

- `/recall input timing` looks for relevant records in all three sources.
- `/distill` considers the conversation and task memory. It uses project records as
  context, not as items to import. An empty session without task memory saves nothing.
- `/distill .lorebook` considers only the project's active records, including lessons.
  It saves new findings useful elsewhere, not a copy of the book. For example, keep a
  game's key bindings in the project and share a verified engine limitation. This mode
  needs no task memory and does not mark a task as distilled.

Both skills read the project book through `lb` at the worktree root, including when
CM owns it. They do not write to it or link it into `~/knowledge`.

## Projects with several release lines

This is optional. An ordinary project needs no settings, and nothing changes for it.

`task-memory context` prints the project, the branch and the release line if it is known:

- **Project**: the origin as `host/path`, with an explicit port and without user, password,
  query or fragment, so every clone and worktree gives the same name. A relative folder is
  resolved from the primary checkout. Without an origin, or with one that is missing there or
  cannot be read safely, it is the path of the repository. All lines of a project share one
  book.
- **Release line**: the local setting `git config branch.NAME.wtReleaseLine LINE` of the
  current branch, made by hand or by a worktree tool. Without it, the current branch itself
  is the line if it matches the regular expression in `git config wt.linePattern`. The name
  of a task branch is never used to guess. `main` and `master` count, as the setting or as
  the current branch, only if another local or `origin` branch matches the expression. A
  line can also stand in the task note.

The archive of a closed task keeps them in its file `source`. What is unknown is left out.

A record can have these fields, only where the release matters:

| Field | Meaning |
| --- | --- |
| `verified_on` | the finding was checked on this line: evidence, not a limit |
| `applies_to` | the user or the source limits the record to this line |
| `family` | a family of lines that the user or the project names |

```sh
lb -C ~/knowledge/books/shop add --title '...' --text '...' --extra verified_on=release_2
lb -C ~/knowledge context --query 'seat timeout' --prefer-extra verified_on=release_2 --prefer-extra applies_to=release_2
```

`recall` puts records of the relevant line first and hides nothing. Outside a repository it
does so for a line that you name. `distill` does not replace or widen a record of one line
with a finding of another, and adds no `verified_on` outside the `applies_to` of a record.

## Books

```sh
lb -C ~/knowledge book                                    # what belongs in each book, is it on this machine
lb -C ~/knowledge book new infra --about "Machines, CI"   # a new one
lb -C ~/knowledge move unsorted:d-0003 --to infra         # from one book to another
```

The root of the collection only includes the books and has no records of its own. To
share a book with another machine, copy its folder and its `[[include]]` in
`~/knowledge/lorebook.toml`. The `id` in the `lorebook.toml` of a book goes with every
copy: two books with one name and two ids are different books. A book that is included
and not on the machine is skipped with a note.

## One collection on several machines

Give `~/knowledge` a private remote and clone it on the other machine. Then, on request:

```sh
knowledge-sync -n   # what would come and go
knowledge-sync      # fetch, move our new records off taken numbers, merge, check, push
```

`lb renumber --books` resolves number collisions in the collection and its books in this
checkout. If both machines appended different books, `lb merge-config` joins the additions
when Git can verify the unresolved file (Git 2.34 or later with the default `ort` strategy).
Other conflicts need a manual merge. Before a push, `lb check --books` checks the root
and every direct include, even outside `books/`. A missing book or an error stops the push.
Warnings alone do not.

## Tests

```sh
tests/run.sh   # in temporary folders with a home of their own, also from a worktree; needs git, jq and lb
```

## License

[MIT](LICENSE)
