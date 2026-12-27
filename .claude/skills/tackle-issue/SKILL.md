---
name: tackle-issue
description: End-to-end workflow to resolve an item from docs/progress_tracker.md (Open Issues) - read the issue, plan, implement, update docs, add/update tests, /verify, commit on develop; merges are handed to the user. Use when the user says "tackle X", "let's fix Y", "move on to Z" and X/Y/Z is a tracker item.
argument-hint: "<issue title or description>"
---

# /tackle-issue — Resolve an Open Issue from the Progress Tracker

End-to-end workflow for picking up an open item from `docs/progress_tracker.md` and shipping it. Encapsulates the loop we run for every fix: read → plan (if non-trivial) → implement → update docs → test → verify → commit.

Use when the user says things like "tackle X", "let's fix Y", "move on to Z" where X/Y/Z is an item in the Open Issues section of `docs/progress_tracker.md`.

---

## Steps

### 1. Locate the issue

- Read `docs/progress_tracker.md` and find the item the user named. It should be in **Open Issues** — anything else is already done.
- The full issue text contains the problem statement, sometimes a proposed fix, and the affected files. Read it in full before touching code: it usually answers the design questions you would otherwise ask.

### 2. Decide on the approach

- **Small / mechanical** (rename, find-and-replace, single-file edit): just do it.
- **Medium** (one module, clear intent): state the plan in 1–3 sentences before implementing, but don't block on confirmation.
- **Large or with open design choices** (multiple modules, async refactors, schema changes, UX-affecting changes): use `AskUserQuestion` to surface the choices first, OR write out the plan and ask for go-ahead. Don't sprawl into a refactor that the user didn't agree to.

If the issue lists two approaches (e.g. "short option" vs "architectural option"), pick the user's stated preference. If unstated, default to the simpler one and call out the tradeoff.

### 3. Implement

- **For a bug, diagnose with `/debugging` first** (reproduce → localize → reduce) so the fix targets the root cause; this step then implements that fix.
- **Apply `/coding-guidelines` to every new identifier you introduce.** Read `.claude/skills/coding-guidelines/SKILL.md` at the start of implementation if you haven't already this session, and at minimum check the language rule (English names + comments for all code; Spanish only for user-facing UI strings). When the legal or business term is Spanish (e.g. `Huella`, `Recibo`, `Factura`), still name code identifiers with the English equivalent (`rawHash`, `receipt`, `invoice`) and mention the Spanish term in a comment if it aids tracing back to the regulation.
- **Keep inline comments few and short.** Default to none; add a one-or-two-line comment only at a critical/non-obvious spot, and never restate the docs milestone you write in step 4 inside the code. Longer blocks are reserved for file headers and test files. See `/coding-guidelines` → "Code structure and comments".
- Read existing call sites before changing signatures — `Grep` first, edit second.
- Track multi-step work with `TodoWrite`. Mark steps complete as you finish them.
- Don't bundle unrelated cleanup into the fix unless the user asked. Dead code touched by the refactor is fair game; dead code in untouched modules is a separate task.
- **Build for testability.** The change must be covered by a test in step 5. If the logic you are adding/changing is UI- or DB-coupled, extract its pure core into a library function (free function or static) as you implement — the dialog/slot keeps a thin wrapper — so it can be unit-tested instead of being trapped in the app exe. The codebase already does this (`sql_lite::garmentImporte`, `Contabilidad::periodRangeFor`, `Facturas::taxBaseFromGross`, `parseVerifactuResponse`, …).

### 4. Update docs (run `/update-docs` command)

Always update these, in order:

- **`docs/progress_tracker.md`** + **`docs/completed_milestones.md`** —
  - Remove the entry from the tracker's Open Issues.
  - Add a milestone entry at the top of `docs/completed_milestones.md`. **Pick the section by the latest *released* version**, per the `/update-docs` §1 rule: if a release has shipped since the top `### Post-<X.Y> development` section was created (compare against "Latest release" in Current Status), start a new `### Post-<latest-release> development — <Month Year>` section rather than appending to the stale one. Format: `- [x] **Title**: what was done, why, key files. Include rationale that wasn't obvious from the diff.`
  - Don't paste the original issue text — write fresh prose that reflects the actual fix.
- **`docs/architecture.md`** if the structure or data model changed (new module, removed module, signal/slot wiring, DB schema).
- **`docs/modules/<name>.md`** or `docs/modules/<name>/README.md` if the module's public API or behavior changed.
- **`docs/INDEX.md`** if files were added/renamed/removed or new concepts introduced.
- **`docs/README.md`** if new doc files were added.
- **`README.md`** if it requires any update.

Leave `docs/ai_agent_instructions.md` alone unless the fix changes the business rules or the agent obligations it holds.

Skip updates that have nothing to do with the fix. Don't pad the diff.

### 5. Cover the change with tests

A compile proves the code links; the suites in `tests/` prove the fix does what it claims and that nothing it touched regressed. Covering the change is part of the fix, because CI and the release pipeline refuse a red suite and an untested change can regress silently.

- Add or update a test for every behaviour you changed or added: extend the module's suite when it has one, create one otherwise. For non-trivial coverage, delegate to the `test-engineer` subagent.
- Make it testable (step 3): unit-test the pure core. Patterns and the seam approach are in `docs/testing/README.md` and `docs/testing/unit_suites.md`: pure helper → link the owning lib and assert inputs → outputs; DB logic → throwaway SQLite DB in a `QTemporaryDir` (`tests/test_sql_lite.cpp`); AEAT response → a captured fixture (`tests/test_verifactu_response.cpp`); a flow across modules → the end-to-end bench with the fake Verifactu server (`docs/testing/e2e.md`); a QPixmap/GUI path → `QTEST_MAIN` under `QT_QPA_PLATFORM=offscreen`; a window or flow the shop clicks through → a UI smoke step (`tests/ui/`, `docs/testing/ui_smoke.md`).
- A new suite is one `.cpp` plus an `add_executable` / `add_test` entry in `tests/CMakeLists.txt`, with the `-o ${CMAKE_BINARY_DIR}/test-results-<name>.xml,junitxml -o -,txt` arguments like the others and any `Qt::Widgets` / `Qt::Sql` the linked header needs.
- If the change touches invoices, `verifactu_*` columns, estado transitions, `n_recibo` numbering, row edit/delete paths or the printed QR, check that part of the diff against `docs/modules/verifactu/verifactu-requirements.md` and say so in the milestone entry (step 4): the `verifactu-compliance-auditor` reviews it at `/release`, before it reaches the shop.
- If a change truly cannot be unit-tested (pure UI wiring), say so in the commit and the milestone, with what a future harness would need.

### 6. Verify

Run `/verify` (build + every suite). A green run is a hard prerequisite for step 7, because a commit on `develop` is what the next release ships. If a test fails, fix the code (or the test, if its expectation was genuinely wrong, and say which in the commit) and re-run; do not skip or loosen a test to get green.

### 7. Commit

- **Single-line subject, hard cap 300 characters** — no body, no `Co-Authored-By` line. "Single-line" describes the *shape* (one paragraph, no separate body); the 300-char cap is the *length* rule. If you cannot fit the explanation in 300 characters, the long-form belongs in the `docs/completed_milestones.md` entry you wrote in step 4, not in the commit message — the message points at the change, the milestone entry carries the rationale. Examples:
  - Typical (fits in 200): `Verifactu Req. 4: new src/backup/BackupManager (VACUUM INTO + PRAGMA integrity_check + 30-day daily/4-year monthly retention) auto on startup + Herramientas->Hacer copia de seguridad ahora`
  - Mechanical: `replace em-dash with ASCII '-' across all source files`
- **Branch**: commit on `develop`, or on a branch cut from an up-to-date `develop` and named after the change (`feature/<topic>`, `fix/<topic>`, `docs/<topic>`, `tests/<topic>`, `ci/<topic>`) and merged back by pull request. A fix for the released version goes on `hotfix/X.Y` cut from `master` (see `/release`, Hotfix). `master` only moves through pull requests, because each merge into it publishes a release.
- Stage only the files this issue touched, by name rather than `git add -A` / `git add .`, so pre-existing unrelated edits in the working tree do not ride along. If you find such edits, leave them alone and call them out in your final message.
- Create a new commit instead of `--amend`: when a pre-commit hook rejects a commit, the rejected one never landed, so `--amend` would overwrite the previous commit.

After the commit:
- Run `git status` to confirm no remaining modifications to the files this issue touched. Pre-existing unrelated modifications still showing as `M` are fine — flag them in your final message but don't fold them in.
- Output the commit hash and short summary.

### 8. Push and merge (only when the user asks)

- On `develop`: `git push origin develop` when the user asks; CI runs on the push.
- On a short-lived branch: push it and open the PR to `develop` (`gh pr create --base develop`), wait for the checks (`gh pr checks <PR#> --watch`), then stop. Merging is denied to Claude in `.claude/settings.json`, so give the user the exact command: `gh pr merge <PR#> --auto --merge --delete-branch`.
- On `hotfix/X.Y`: follow `/release`, Hotfix; the merge into `master` publishes.

---

## When NOT to use this skill

- The user asks a question (no fix implied).
- The work spans multiple unrelated issues — handle one at a time.
- The "issue" is really a design discussion that hasn't crystallized into the tracker yet.

---

## Memory of past fixes

When the user says something like "I just want a single doc update", do not run the full workflow. The skill is the *default* shape for "fix issue X" — not a mandatory template. Use judgment.
