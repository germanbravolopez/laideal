# La Ideal — Claude Code Instructions

Read `docs/ai_agent_instructions.md` before starting a task: it holds the business rules (tickets, quarter lock, Verifactu) that the code does not explain. `docs/progress_tracker.md` lists what is open; `docs/INDEX.md` finds any file or concept.

## Build and test

`make.ps1` puts the Qt 6.4.3 + MinGW 11.2 + Ninja toolchain on `PATH` itself and CI runs the same targets, so use it rather than bare `cmake` / `ctest`. Run it, `cmake`, `ctest` and `releases\release.ps1` in the PowerShell tool; use the Bash tool for everything else, git included, because it is faster here and pipes UTF-8 cleanly.

```powershell
.\make build                    # Release build into build\
.\make test                     # build, then every suite (what CI's build job runs)
.\make test -Filter <regex>     # build, then only the matching suites
scripts\check.ps1 [-Docs]       # build + every suite, stops at the first failure; -Docs adds mkdocs build
```

- After a code change, run `/verify` before saying the work is done, then `/update-docs`. A Stop hook reminds you when `src/` or `tests/` changed after the last `ctest` run.
- `Permission denied` when linking `laideal.exe` means the app is running; ask the user to close it.
- `.\make ui-smoke` (also part of `.\make regression`) takes over the mouse and keyboard, so ask the user before starting it.
- `aeat_xsd` is skipped unless Python has `lxml` (`python -m pip install lxml`), so a green run without it has not checked the AEAT XML.

## Project rules

- The repository is public, so no shop data (database, log, backup, settings file, real NIF or client names) goes into code, tests, fixtures, issues or commits.
- Work goes on `develop` or a short-lived branch cut from it; `master` moves only by pull request, and merging into `master` publishes release X.Y to the shop through CI. A fix to the released version goes on `hotfix/X.Y` cut from `master`, so it ships without the unreleased work on `develop`.
- Commit messages are one line of at most 300 characters, because the rationale goes in the milestone entry. Commits, pull requests and comments carry no Claude attribution (no `Co-Authored-By`, no session link): they are published as the user's own.
- Merging pull requests, creating or editing GitHub releases and pushing tags are denied in `.claude/settings.json`, because a merge to `master` publishes to the shop and cannot be undone. When checks are green, stop and give the user the exact command to run (`/release` and `/tackle-issue` say which).
- The `verifactu-compliance-auditor` runs during `/release`, on everything since the previous release, not on every change. A change that touches invoices, numbering, estado or the printed QR is checked against `docs/modules/verifactu/verifactu-requirements.md` as part of your own review and says so in its milestone entry, so the audit covers it.
- Tests and tools talk to the fake Verifactu / AEAT servers (`docs/testing/e2e.md`), because a record submitted to AEAT is a legal record that cannot be withdrawn. `.\make aeat-real` uses the issuer's certificate and is left to the user; `.\make aeat-dry` is the same run against the fake server.
- Legal and product decisions are the user's, because they answer for the invoices and the shop: ask, and keep working on what does not depend on the answer.

## Model orchestration

The main session plans, takes design decisions, writes the hard parts and reviews everything before it is called done. This is the user's standing request to delegate; it overrides any default against spawning subagents. Pick the tier per task:

- `haiku`: mechanical, fully specified, easy to check (searches with `Explore`, one edit across many files, running the build or `ctest` and reporting only failures, tallies for `docs/INDEX.md`, `dead-code-finder`).
- `sonnet`: clear intent in one module (implementing a design already agreed, `test-engineer`, drafting `/update-docs` edits, `/debugging` steps 1-3, `guidelines-auditor`).
- `opus` or the main session: design choices, cross-module or async changes, schema migrations, anything legal or irreversible, and the final review.

When unsure, go one tier higher for code that ships and one lower for read-only searches, because a weak search is cheap to redo and a wrong edit is not. Do small jobs (one file, one grep) inline, since a subagent starts cold and re-reads context. Set `model` explicitly on built-in agent types (`Explore`, `general-purpose`); project agents carry it in their frontmatter. Brief a subagent like a colleague who has not seen the conversation: goal, exact files, constraints, what not to touch, expected output format. Give each file one writer when subagents run in parallel. Treat subagent output as a draft and check its diff before relaying it.

Before reporting a task finished, read the full `git diff` (correctness, edge cases, `/coding-guidelines`, no unrelated edits, no shop data or secrets) and confirm `/verify` is green and the docs are updated. File findings you do not fix in `docs/progress_tracker.md`, because chat is not kept.
