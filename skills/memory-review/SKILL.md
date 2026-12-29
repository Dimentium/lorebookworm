---
name: memory-review
description: Review a book or topic for outdated, duplicated or misplaced knowledge. Report first and wait for approval before changing records.
disable-model-invocation: true
---

# Review the local Lorebook collection

1. Scope the review to the requested book or topic. `lb -C ~/knowledge book` lists the books and what belongs in each. With no argument, start with the current project's book and `unsorted`; if both are missing or empty, ask for a topic or book. Review the whole collection only on explicit request. Use the task's project, not the worktree name.
2. For a topic, run `lb -C ~/knowledge search 'topic' --limit 8`. For a book, run `lb -C ~/knowledge/books/NAME list`, `check` and `conflicts`. Exit 8 is a warning, not a reason to repeat a command. A clean check does not prove that the knowledge is current.
3. Inspect candidates via `lb -C ~/knowledge show 'book:KEY' --full`. Compare with newer records, actual code, user decisions and cited evidence. Check for cross-book duplicates from the root. Distinguish machine-specific observations from rules. Do not infer a fact is obsolete just because it is old; say when unverified. Keep history that explains a decision.
   - Records of different release lines (`verified_on`, `applies_to`) are not duplicates or outdated only because the lines differ. Do not propose to merge, replace or widen them without evidence for each line.
   - A record without these fields is normal. Do not propose to fill them in from a guess.
4. For each record of `unsorted`, propose the book it belongs in, a new book for several records of one subject, or its removal.
5. Report only actionable findings: number, book:key, proposed action (correct, shorten, move, replace or retire), reason. A similarity warning alone is not evidence of duplication. Change nothing and wait for approval. Keep the numbers stable.
6. Apply only approved changes through `lb` in the owning book. Re-read the current version first; stop on unexpected edits.
   - Move: `lb -C ~/knowledge move book:KEY … --to BOOK`. It moves all or nothing, names linked records that must go along, and notes texts that still name the old place: correct those with `lb edit`. `--dry-run` shows the result first.
   - New book: `lb -C ~/knowledge book new NAME --about 'What belongs in it'`.
   - Never edit `.lorebook/` by hand.
7. Check each changed book, summarize local changes and leave Git, task notes and other sessions' edits alone.
