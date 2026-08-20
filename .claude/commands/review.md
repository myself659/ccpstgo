---
argument-hint: [base-branch]
description: Review the current diff against a base branch
---

!`git diff $ARGUMENTS...HEAD`

Review the diff above, following `.claude/skills/code-review/SKILL.md` —
its checklist, its `quick-scan.sh`, its severity grouping. Don't duplicate
that here.

This exists as a command rather than "just use the skill" for one reason:
the `!` line above runs before the model sees anything, so the diff is
already in context instead of costing a tool call — and `$ARGUMENTS` lets
you point it at any base branch. That pre-injection is the only thing a
command gives you that a skill doesn't.
