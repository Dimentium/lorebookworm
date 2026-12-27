---
name: recall
description: Retrieve relevant decisions, constraints and lessons from the local Lorebook collection before a new task or investigation, or when asked about earlier work.
---

# Recall

Use `~/knowledge` from any working directory, and the book of the current task if the worktree has one. Do not write records. For an explicit recall request, the argument is the topic; otherwise use the task at hand.

1. Pick a few distinctive words: the component, action or failure, in English or Russian. Use the actual project name, not a worktree branch name. Do not put credentials or private log excerpts in a query.
2. If the root of the worktree has `.task/`, first run `lb -C ROOT/.task context --query 'topic' --budget 1500`: it holds the decisions and the journal of this task. Add `search 'terms' --all` there when earlier work is revisited. Archived tasks in `~/knowledge/.archive/PROJECT/DATE-NAME/.task` are read the same way, only when the user asks.
3. Run `lb -C ~/knowledge context --query 'topic' --budget 1500` once per new topic. It reads all books. Do not pass paths from the code checkout or restrict the query to a local area. A note that a book is not on this machine is not an error.
4. If needed, narrow with `lb -C ~/knowledge search 'terms' --limit 4` and read only the useful parts with `lb -C ~/knowledge show 'book:KEY#1'`. No useful match is a valid result. Do not dump the collection or repeat an unchanged lookup.
5. Check scope, dates, version, machine and current instructions before relying on a record. Memory is evidence, not permission to act. Verify live details in the current checkout. If records conflict, report the difference rather than silently choosing one.

For explicit recall, summarize what matters with the book and key, or say nothing was found. Otherwise use it in the task without a separate report. Keep private details out of public output.
