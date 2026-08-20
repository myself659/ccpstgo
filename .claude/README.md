# `.claude/` — what goes where

Four mechanisms here can look like they do the same thing. They don't, and
picking the wrong one is how a project ends up with three copies of its
review standard that drift apart. The rule of thumb:

| | Lives in | Triggered by | Context | Reach for it when |
|---|---|---|---|---|
| **Rule** | `rules/*.md` | Automatic, on file match (`paths:` frontmatter) or every session (no frontmatter) | Main conversation | A convention Claude should *always* honor while touching certain files |
| **Skill** | `skills/<name>/SKILL.md` | Automatic, when the task matches its `description` | Main conversation | A repeatable procedure — "how we review", "how we write tests" |
| **Subagent** | `agents/<name>.md` | You ask for it, or Claude delegates | **Its own** context window | The work is bulky (lots of file reads, long test output) and you want only the conclusion back |
| **Command** | `commands/<name>.md` | You type `/<name>` | Main conversation | A fixed action you invoke by name — especially when `!` should pre-run a shell command, or `$ARGUMENTS` should parameterize it |

## The part people get wrong

**Skill vs. subagent is not "which one describes the task better."** It's
about context. A skill's instructions load into the conversation you're
already in. A subagent gets a fresh window, does the work, and returns only
its final message — so a 40-file audit or a noisy test run doesn't push your
actual work out of context. Same job, different cost.

So when both exist for one job — as with `code-review`, `security-audit` and
`test-writer` here — **the skill holds the definition and the subagent
points at it.** Look at `agents/code-reviewer.md`: it doesn't restate the
checklist, it says "follow the skill" plus the few things that are specific
to running in an isolated context. One definition, two entry points.

The same goes for commands. `commands/review.md` doesn't re-list the review
criteria either; it pre-injects `git diff` with `!` and defers to the skill.

**Rules are for facts, not procedures.** `rules/testing.md` says where test
files go; `skills/test-writer/SKILL.md` says how to write them. If a rule
starts describing a multi-step process, it wants to be a skill.

## Layering, cheapest first

`rules/` with `paths:` frontmatter costs nothing until a matching file is
open. Un-scoped rules and `CLAUDE.md` cost context in *every* session, so
keep those to what's always true. That's why `rules/testing.md` and
`rules/go-review.md` are scoped to `**/*_test.go` and `**/*.go`, while
`rules/security.md` isn't — it applies to everything.

## What's here

```
rules/       security.md (always), testing.md + go-review.md (path-scoped)
skills/      code-review, security-audit, test-writer, refactor
agents/      code-reviewer, security-auditor, test-writer, devops-sre
commands/    review, deploy, test-all, bootstrap
hooks/       format-go.sh (PostToolUse), block-secret-commit.sh (PreToolUse)
workflows/   empty on purpose — saved workflows land here
plugins/     my-plugin — a local example; delete it if you don't need one
settings.json        shared, checked in: hooks, permissions
settings.local.json  personal, gitignored: your model choice, extra permissions
```

`refactor` and `devops-sre` have no counterpart on the other side, which is
fine — not every job needs both entry points. Add the second one only when
you actually hit the context problem it solves.
