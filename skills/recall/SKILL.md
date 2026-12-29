---
name: recall
description: Search task, project and personal memory before a new task or investigation, or when asked about earlier work.
---

# Recall

For an explicit recall request, the argument is the topic; otherwise use the task at hand. Read only. Find ROOT with `git rev-parse --show-toplevel`, even from a subdirectory. Outside a worktree, or for a topic that is not about a project, use only `~/knowledge` and skip everything about Git. Release lines then matter only if the user names one: use that name in step 4, also without a repository.

1. Pick a few distinctive words: the component, action or failure, in English or Russian. Use the actual project name, not a worktree branch name: `task-memory context` prints it. Do not put credentials or private log excerpts in a query.
2. If the root of the worktree has `.task/`, first run `lb -C ROOT/.task context --query 'topic' --budget 1500`: it holds the decisions and the journal of this task. Add `search 'terms' --all` there when earlier work is revisited. Archived tasks in `~/knowledge/.archive/PROJECT/DATE-NAME/.task` are read the same way, only when the user asks.
3. If `ROOT/lorebook.toml` exists and ROOT is not `~/knowledge`, run `lb -C ROOT context --query 'topic' --budget 1500`. Follow the project's rules. Read even CM-owned books through `lb` at ROOT, not in the `.lorebook/` export. No project book is normal.
4. Always run `lb -C ~/knowledge context --query 'topic' --budget 1500` once per new topic. It reads all personal books. Do not pass paths from the code checkout or restrict this query to a local area. A note that a book is not on this machine is not an error.
   - If a release line is relevant and known, add `--prefer-extra verified_on=LINE --prefer-extra applies_to=LINE`. It is the line that the user names, in any folder, otherwise the one of `task-memory context` or of the task note. Use its exact name. Without a line, run the plain query and do not ask.
   - Only if the user or the task explicitly asks about a family of lines, use `--prefer-extra family=NAME` in a query of its own.
   - Never use `--extra` for these fields: it hides shared knowledge, and most records have no such field.
5. If needed, narrow the lookup in the same source with `lb -C SOURCE search 'terms' --limit 4` and `lb -C SOURCE show 'KEY#1'`. Keep the book prefix for personal hits. Do not dump a book or repeat an unchanged lookup. If a lookup fails, name the failed source and continue with the others. A failed lookup is not an empty result.
6. Check scope, dates, version, machine and current instructions before relying on a record. A preferred record comes first; that does not prove that it applies. `verified_on` says where it was seen, not where it ends: on another line, check it before use. `applies_to` limits a record to the lines that it names. Without these fields the scope is what the text says, otherwise unknown. A line name of another project means nothing here. Memory is evidence, not permission to act. Verify live details in the current checkout. If records conflict, report both sources and the difference rather than silently choosing one.

Keep keys distinct by source: `task d-0001`, `project d-0001`, `personal infra:d-0001`. For explicit recall, summarize each finding once with all relevant sources and keys, or say nothing matched. Otherwise use the findings without a separate summary. Keep private details out of public output.
