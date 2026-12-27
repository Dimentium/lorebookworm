## Personal memory

At the start of work and after context compaction, follow the `task` skill
(`~/.agents/skills/task/SKILL.md`) to load `TASK.local.md` and `.task/` at
the worktree root. Keep them up to date without asking. If missing, offer to
create task memory once, even for a small task. Create it only with approval.

At the start of a new substantive task or investigation, use `recall`
(`~/.agents/skills/recall/SKILL.md`) to search the current task, the project's
own Lorebook if present, and `~/knowledge`. Do not repeat the search for every
message. Respect the project's rules. Its book is read-only for these skills.

Use the skills at `~/.agents/skills/<name>/SKILL.md` even if they are not
listed by the CLI. An explicit skill request such as `$distill` in Codex is
equivalent to `/distill`. Never run `distill` on your own. Add to personal
memory only for an explicit distillation request or when the user asks to
remember a specific item. At the end of `distill`, automatically commit only
that run's results in `~/knowledge`. Other memory commits and any publication
require separate instructions. For `memory-review`, propose changes first and
wait for approval before applying them.
