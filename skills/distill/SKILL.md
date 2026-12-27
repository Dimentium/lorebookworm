---
name: distill
description: Save durable knowledge from the current task, conversation or specified notes to the local Lorebook collection. Only on the owner's request.
disable-model-invocation: true
---

# Distill

`/distill` authorizes one local pass and an automatic local commit of its results unless the owner opts out. Apply the requested focus or exclusions. For a separate request to remember one item, save only that item without committing.

The collection is `~/knowledge`. Its records are in books, one folder each; the root only includes them and takes no records.

1. **Source.** Do not create task memory or close tasks.
   - By default: the current conversation and the task memory at the root of the worktree, if present. First take its hash with `task-memory hash` and keep it for step 8. Then read `TASK.local.md`, the decisions (`lb -C ROOT/.task list --kind decision`, `show KEY --full`) and the journal (`list --kind log`). Read every log entry that a decision names in `why` and every one whose title promises something durable. The journal also holds findings that no decision took up.
   - `pending`: `task-memory pending` lists archived tasks that are not distilled. Work through them one at a time, each as its own source, without this conversation. Run `task-memory` in the folder of that task.
   - The name of a task: a first word that is the branch or the folder of another worktree of this repository (`git worktree list`). Read the task memory of that worktree as above and run `task-memory` there. Words that name no worktree, file or folder are the focus.
   - A file or folder: only that, not unrelated conversation. If the folder holds a task memory, read it as above and run `task-memory` there.
2. **Select.** Keep decisions with their reasons, lasting corrections, reproducible findings, recurring failure causes and useful sources. Separate the owner's decisions from technical evidence. Drop status, logs, temporary identifiers, speculation, rejected suggestions presented as decisions, and facts obvious from code or Git. Old notes can hold what is no longer true: leave it out. Never copy secrets, private work data or transcripts into personal memory. It is fine to save nothing.
3. **Choose a book for each item.** `lb -C ~/knowledge book` lists the books and what belongs in each. One pass may write to several books. Prefer the book of the project for project-specific knowledge and a shared book for what is useful elsewhere; when unsure, the project. The worktree name need not be the project. Do not duplicate a fact or force it into a book.
   - A single item that fits no book goes to `unsorted`, without a question.
   - Ask once, before the first write, only if a new book makes sense: the project of the task has none, or several items share a new subject. Propose a name and a purpose. After a yes: `lb -C ~/knowledge book new NAME --about 'What belongs in it'`, then go on. After a no, or when nobody can answer: `unsorted`.
   - A book that is listed as not on this machine: never make it again and do not write its items elsewhere. Skip them and name them in the report.
4. **Compare.** Before the first write, note existing changes with `git -C ~/knowledge status --short --untracked-files=all`. For each item run `lb -C ~/knowledge search 'specific terms' --limit 5` across the books and inspect relevant hits with `lb -C ~/knowledge show 'book:KEY' --full`. Skip duplicates. Update an existing record in its own book if the scope is unchanged. Do not overwrite newer evidence from older notes.
5. **Write** through `lb -C ~/knowledge/books/NAME` only, below `lb -C BOOK`. Use the local key without the book prefix. If you write texts to files for `--file`, make a new folder with `mktemp -d` first and use only that one: another session can distill at the same time. One item per record, a self-contained first paragraph, a short reason and a dated source (project/task, tested version or public reference). Use plain English by default. Never use `--ref` for paths in an unrelated repository.
   - Decision: `lb -C BOOK add --title '...' --text '...'`. For a reference or finding add `--kind doc --slug short-unique-name`.
   - Clarification: read the full local record first, then `lb -C BOOK edit KEY --base VERSION --text '...'`. Preserve relevant evidence. For an explicitly superseded decision, add a new decision with `--replaces KEY` in the same book.
   - If the meaning is in doubt, evidence conflicts, or a proposed change would broaden a rule, leave that item alone and ask once in the report. Do not ask for routine entries. Exit 5: re-read before reconciling. Exit 8: saved with warnings; inspect them, never repeat the write.
   - Record keys of the task book (`d-0001`, `log-0001`) mean nothing outside it: never cite them in durable records.
6. **Check** each changed book with `lb -C BOOK check`.
7. **Report** the keys added or updated as `book:KEY`, omissions briefly and any unresolved choices with a proposed resolution. For each item in `unsorted` name the book it could go to. Ask only about real requirements that would otherwise be lost and need a decision. State that changes are local.
8. **Mark.** If the source was a task memory and the whole of it was considered, run `task-memory distilled HASH` with the hash of step 1, also when nothing was worth saving. If it answers `changed`, something was written during the pass: say so, or take a new hash and distill what is new. Do not mark it after a pass limited by a focus, while a question from step 5 is open, or when items were skipped for a missing book: say that it stays unmarked, so that nothing is lost.
9. **Commit.** If records changed and the checks passed (warnings alone are fine), commit once in `~/knowledge` without asking. Inspect the diff and include only what this run wrote: record files, and for a new book also its `lorebook.toml` and the root `lorebook.toml`. If any of those files already had changes or you cannot isolate this run, skip the commit and explain why. Use `git add -- PATHS` for new files and `git commit --only -m '…' -- PATHS` with the exact paths and a descriptive message. Leave unrelated staged changes alone. Report the short commit hash or why changes remain uncommitted.

Do not edit the export by hand, push or change other files.
