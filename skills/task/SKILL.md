---
name: task
description: Working memory of the current task - TASK.local.md and the temporary Lorebook .task/. Use at the start of work, after compaction, when a result, decision or correction appears, before repeating or revising earlier work, and to create or close the memory of a task.
---

# Task memory

One worktree holds one task. Its memory stands at the root of the worktree, outside git:

- `TASK.local.md`: the state now. Rewritten freely.
- `.task/`, kind `log`: the journal of the task. Only grows.
- `.task/`, kind `decision` (`d-`): what matters from the journal for further work.

The script `task-memory` is in the `PATH`. ROOT is the root of the worktree. Read and write the book only with `lb -C ROOT/.task`.

## Start, resume, after compaction

1. Run `task-memory status`. If there is no memory, offer once to create it, however small the task is. Create it only after a yes: `task-memory init 'Title' "$(task-memory context)"`, then fill in what is known and add the first log entry. After a no, do not ask again in this task. If there is a memory and nobody wrote into it yet (`wt new` makes it), fill it in without asking.
2. Read `TASK.local.md` in full and the last log entry (`lb -C ROOT/.task show log-NNNN --full`). Read the records that the note names for the current step.
3. Compare with `git status` and the branch. If something differs, go further back in the log and correct the note.
   `task-memory context` names the project and the branch, and a release line only if Git settings name one. No line is normal: do not ask for one and do not guess it from names. Keep a line that the user or the project states in the note, with its source. If the note and Git name different lines, write both down as open and rely on neither.
4. For substantive work, recall the topic as the `recall` skill says.

## While working

Write when a result appears, not at the end of the session. First the log, then `d-` if needed, then the note. This needs no approval.

**Log**: one entry per meaningful episode, in as much detail as a successor needs: requirements and corrections of the user, decisions with reasons, findings with sources (also intermediate ones), failed attempts, rejected options, results of tests and builds. Not single commands or file reads. Test: without this entry, could the next agent repeat work, decide wrongly or lose a requirement? Never edit, replace or retire a log entry; correct it with a new one.

    lb -C ROOT/.task add --kind log --title '...' --text '...'

**`d-`**: a decision, constraint or important finding that further work must respect. Short and clear on its own, with links to the entries behind it. Not every log entry needs one.

    lb -C ROOT/.task add --title '...' --text '...' --why log-0012 --why log-0014 [--replaces d-0003]

For a long text use `--file FILE` in place of `--text`.

**`TASK.local.md`**: keep the headings of the template and about 1000-1500 tokens. Rules of the user that are in force always stand there in full. Give decisions in one line with their key. Mark the status of each item of the plan, and name the records to read before an item. Remove what is out of date: the history is in the log.

No secrets in any of these.

## Looking back

Search the task book before you repeat an investigation, revise a decision, return to a postponed step or resolve a contradiction, and when the user refers to earlier work:

    lb -C ROOT/.task search 'words' --kind decision
    lb -C ROOT/.task search 'words' --all

`--all` adds replaced decisions. Follow `why` with `show KEY`. Do not list or read the whole journal.

Memory of another worktree (`git worktree list`): read it only when the user asks, and never change it. Write what you use from it into your own log, with the source. One exception: when you make a worktree for another agent, write its plan into the new `TASK.local.md` before that agent starts.

## Closing

Only when the user asks. Bring the note up to date. A task of `wt` is closed with `wt done`, which archives the memory and removes the worktree. Otherwise run `task-memory close`: it moves the memory to `~/knowledge/.archive/`. If it says that the memory is not distilled, tell the user and offer `/distill`; use `--undistilled` only if the user chooses to close without it. The archive keeps the project, the branch and a known release line in its file `source`. Never remove a worktree before its memory is closed: git deletes these files without a warning.
