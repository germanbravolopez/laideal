---
name: release
description: Ship release X.Y end-to-end (or a hotfix from hotfix/X.Y) - pre-flight checks, version bump in CMakeLists.txt and the English + Spanish release notes, pull request to master with CI checks, code review and the Verifactu compliance audit in parallel, then hands the user the merge command (the merge publishes the GitHub Release), back-merge into develop. Use only when the user explicitly asks to release, ship or cut a version.
argument-hint: "<X.Y>"
disable-model-invocation: true
---

# /release — Ship a Release X.Y End-to-End

Executes the flow described in the **Development workflow** (Release X.Y, Hotfix, Branch protection) and **Release procedure** sections of `CONTRIBUTING.md`: make `develop` release-ready, open a pull request `develop` -> `master`, let CI and the reviews run in parallel, then the user merges it. Merging is the release: the push to `master` runs `.github/workflows/ci.yml` (`build` + `release` jobs), which tags `X.Y` on the merge commit and publishes the GitHub Release from the exe it just tested. There is no tag step. Then `master` is merged back into `develop`.

Claude does not merge or publish: `gh pr merge`, `gh release create/delete/upload/edit` and tag pushes are denied in `.claude/settings.json`, because the merge publishes to the shop and cannot be undone. When checks and reviews are green, stop and give the user the exact command (step 6).

Use when the user says "release X.Y", "ship X.Y", "cut release X.Y". Reject if no version is given — ask for it.

`CONTRIBUTING.md` is the source of truth. If a step here ever drifts from it, CONTRIBUTING wins; update this skill afterwards (`/update-skills`).

---

## Preconditions (check before doing anything)

1. **Branch.** On `develop` (release) or `hotfix/X.Y` cut from `master` (see *Hotfix* below), up to date with its remote. Every change the release ships is already on `develop`. If the user is on another branch with unmerged work, ask whether to merge that first.
2. **Working tree is clean** (`git status` has no unstaged/untracked changes). If dirty, ask the user whether to commit, stash, or abort. Do not silently include stray edits in the release commit.
3. **Version argument is in `X.Y` form** (e.g. `8.2`, not `v8.2` or `8.2.0`). It must be **greater** than the latest release (and the current `project(laideal VERSION ...)` in `CMakeLists.txt`). If equal or lower, abort.
4. **`releases_notes.txt` and `releases_notes_es.txt` both have an `X.Y` section** (or will after step 1). The `release` job **fails** if either is missing or empty: together they become the GitHub release body (Spanish first, then English), which is also what the in-app updater shows the shop before installing. Hard gate, verified on the PR by the `release` dry run.
5. **No existing `X.Y` git tag and no existing `X.Y` GitHub release.** `git tag -l X.Y` must be empty; `gh release view X.Y` must 404.

If any precondition fails, stop and surface the problem — don't try to "fix it up" without asking.

---

## Steps

### 1. Pre-flight the release-ready checklist (CONTRIBUTING, Release X.Y step 1)

`develop` must be release-ready before the version-bump commit. Verify each item; if missing, fix it and stage the change for the bump commit (do not commit yet):

- [ ] **`CMakeLists.txt`** — `project(laideal VERSION X.Y ...)` bumped to the target version.
- [ ] **`releases_notes.txt`** — a new `X.Y` section at the **top** with customer-facing changes in **English** (Inno Setup shows this file when the installer runs in English; its section is the English half of the GitHub release body). Match the existing entries' tone. If missing, draft one from `git log` since the previous release tag and ask the user to confirm/edit before committing.
- [ ] **`releases_notes_es.txt`** — the same `X.Y` section in **Spanish** (the shop's language: Inno Setup shows it when the installer runs in Spanish, and Ayuda → Notas de la versión shows it when the app language is `es`). Same structure and version header as the English file; the `release` job refuses to publish without it and `test_appsettings` checks both files list the same versions. Keep both files UTF-8 with BOM.
- [ ] **`docs/progress_tracker.md`** — Current Status "Latest release" describes only the new release (no "previous release" trailer).
- [ ] **`docs/completed_milestones.md`** — the milestone entries cover what shipped; suffix the top `### Post-<X.Y> development` header with `(shipped in X.Y)`.
- [ ] **`docs/` and `README.md`** — run the `/update-docs` skill (or follow its checklist by hand); if anything user-visible, build-related, or workflow-related changed since the last release tag, the docs must reflect it. If nothing user-visible changed, this is a no-op.
- [ ] **Declaración responsable (`src/verifactu/producerdeclaration.cpp`, `currentSignature`)** — when the release changes invoicing or the Verifactu records (always for 12.0), set the signature date to the release day (Germán signs the declaración for this version). The address comes from the settings and the place is fixed.
- [ ] **Smoke test, part 1** — the pull request in step 4 runs the automated UI smoke test (`ui-smoke` job, blocks A-E on the installed UI-test build against the fake AEAT, see `docs/testing/ui_smoke.md`). When it is green, do `docs/testing/smoke_test.md` part 1: look through its `ui-smoke` artifact (M4: `report.md` and the step screenshots) and, when the release changes the direct AEAT client, ask the user to run `.\make aeat-real -Settings <file>` (AEAT pre-production with the issuer's certificate) and keep its report (M6); it signs with the certificate and sends to AEAT, so Claude does not run it. Skip only for a docs-only release. Part 2 (*Comprobar tras actualizar*, `laideal.exe --self-check`) is run by the shop user after installing; with a copy of the shop's data here you can run it before publishing too. For what a release changes, prefer a `test_e2e_app` scenario or a UI smoke step (`tests/ui/`); add a self-check or manual row only for what no test can see. A bug found here or in the shop's report is fixed on `develop` with `/debugging` (root cause + regression test), then re-checked.
- [ ] **Coding-guidelines audit (optional, recommended after a large cycle)** — delegate to the `guidelines-auditor` subagent (method in `.claude/skills/coding-guidelines/audit.md`) and fold real Tier-1 findings into the release or into the tracker.
- [ ] **Bundled Qt translation (only if Qt was upgraded since the last release)** — `resources/i18n/qtbase_es.qm` is copied from `C:\Qt\<version>\mingw_64\translations\qtbase_es.qm` and embedded in the exe (the release runs windeployqt `--no-translations`). If the Qt version bumped, refresh this file from the new Qt so the Spanish standard-dialog strings match the shipped Qt. If Qt is unchanged, no-op.

### 2. Commit the version bump

Stage `CMakeLists.txt`, `releases_notes.txt`, `releases_notes_es.txt`, `docs/progress_tracker.md`, `docs/completed_milestones.md`, and any other docs touched in step 1. Commit on `develop` as a **single** commit, single-line message in project style:

```
release X.Y - <one-line summary of what this release ships>
```

The summary should mention the headline customer-facing change(s). Example from history: `release 8.1 - quick-turn bugfix / UX release on top of 8.0: ...`.

### 3. Local build + the suites the release touches

A Release build into `build\`, then the suites the release touches. CI runs every suite on the pull request, so this only catches a break before reviewers spend time on it.

```powershell
.\make test -Filter <regex>
```

Expected: `build\src\app\laideal.exe` exists, no build errors, the selected suites pass. If the build or a test fails, stop: fix on `develop`, commit, rerun, so reviewers never spend time on broken code.

This step does **not** produce the customer-facing zip / installer; the `release` job does, from the merge commit on `master`.

### 4. Open the pull request `develop` -> `master`

`master` is protected: pull requests only, required checks `build`, `ui-smoke` and `release`, administrators included. Push `develop` and open the PR; the merge comes in step 6.

```powershell
git push origin develop
gh pr create --base master --head develop --title "Release X.Y" `
    --body "Release X.Y - see the X.Y section of releases_notes.txt / the GitHub release."
```

Capture the PR number (`gh pr view --json number -q .number`).

### 5. In parallel: CI checks, code review, Verifactu compliance audit

Start all of these at once and wait for all:

- **CI.** The PR runs `build` (compile + `ctest`), `ui-smoke` and the `release` dry run (version, notes and installer checked; the installer is kept as the `installer` artifact to try by hand). `gh pr checks <PR#> --watch`. Never merge around a red check.
- **Review.** `/code-review medium <PR#>` — high-confidence findings without the false-positive volume of the broader tiers. Escalate deliberately: `high` for weeks of accumulated changes, `max` / `ultra` reserved (`max` produced too much volume for the gain at 8.4). If the diff is too big to review as one unit, review commit by commit (`git log master..develop`).
- **Verifactu / accounting audit.** Run the `verifactu-compliance-auditor` subagent on `git diff <previous-tag>..develop -- src/`. This is where the audit happens: changes are not audited one by one during development, so the milestone entries of the cycle that mention invoices, numbering, estado or the QR are the starting points. It checks the ten Verifactu requirements and whether a closed quarter can change. Skip it only when the diff touches none of `src/verifactu/`, invoice payment / cancellation / rectification, `n_recibo` numbering, the `ingresos` schema or `verifactu_*` / `fecha_anulacion` columns, row edit/delete paths, backups, the printed QR or the Contabilidad figures, and say so. Its "should-fix" findings are treated like genuine bugs.

**What to do with the findings**:
- **Genuine bugs / regressions / release-blockers**: fix on `develop`, push (the PR updates and CI reruns). Re-run the review if the fixes are non-trivial. The merge waits until they are addressed.
- **Low-confidence or nitpick findings**: surface them to the user with a one-line summary and let the user decide per item. Anything touching Verifactu, AEAT submission, accounting totals or DB writes is surfaced, never dismissed, because those are legal records.
- **Findings outside the release scope** (pre-existing issues, unrelated modules): file them in `docs/progress_tracker.md` Open Issues; do not block the release on them.

Proceed to step 6 only once the user has confirmed the review is clean (or that remaining findings are intentionally deferred), and the smoke test part 1 is done.

### 6. Hand the merge to the user (this publishes)

Stop here and give the user the command, with the PR number filled in:

```powershell
gh pr merge <PR#> --auto --merge
```

`--merge` keeps every commit on `master` a release (not `--squash` / `--rebase`). `--auto` merges once branch protection is satisfied. No `--admin` (administrators are bound by the protection rule) and no `--delete-branch`, which would delete `develop`. Continue with step 7 when the user says it is merged.

### 7. Watch the publishing run

The push to `master` runs `ci.yml` again: `build`, then `release`, which tags `X.Y` on the merge commit and creates the GitHub Release.

```powershell
gh run watch (gh run list --workflow=ci.yml --branch master --limit 1 --json databaseId -q '.[0].databaseId') --exit-status
gh release view X.Y
```

`gh release view X.Y` must show 3 assets (`X.Y.zip`, `laideal_setup_X.Y.exe`, `laideal_setup_X.Y.exe.sha256`; without the `.sha256` the in-app updater refuses the installer) and a bilingual body (`## Español` then `## English`, both clean bulleted lists).

**If the run fails**, read the failed step (`gh run view <id> --log-failed`) and diagnose with the user. Common causes: version not higher than the latest release, no `X.Y` section in a notes file, or the `windeployqt` assertion / UI-test marker check in `releases\package.ps1` tripped. The merge commit is already public: fix forward on `develop` (a new PR; the failed run can be re-run if the cause was transient). Deleting a tag or release is the user's call (`gh release delete` and tag pushes are denied to Claude).

#### Local fallback (only if GitHub Actions is unavailable)

On the release merge commit (`master`), build locally; the user runs the final `gh release create` (denied to Claude, it publishes). `release.ps1` runs configure -> build -> `ctest` -> `releases\package.ps1`; `--target master` makes `gh release create` tag the merge commit:

```powershell
.\releases\release.ps1 X.Y   # artifacts in build-release\

$ver = 'X.Y'
$tmpNotes = Join-Path $env:TEMP "laideal_release_$ver.md"
# Same bilingual body as the CI release job: Spanish section first, then English.
function Get-Section([string]$file) {
    $raw = Get-Content $file -Raw
    $m = [regex]::Match($raw, "(?ms)^$([regex]::Escape($ver))\r?\n(.*?)(?=^\r?\d+\.\d+\r?\n|\z)")
    if (-not $m.Success) { throw "No section for $ver found in $file" }
    return $m.Groups[1].Value.TrimEnd()
}
$body = "## Español`n`n$(Get-Section 'releases_notes_es.txt')`n`n## English`n`n$(Get-Section 'releases_notes.txt')"
Set-Content -Path $tmpNotes -Value $body -Encoding utf8

gh release create $ver `
    build-release/$ver.zip `
    build-release/laideal_setup_$ver.exe `
    build-release/laideal_setup_$ver.exe.sha256 `
    --target master --title "Release $ver" --notes-file $tmpNotes

Remove-Item $tmpNotes
```

If the protection rule itself blocks the merge while Actions is down, CONTRIBUTING (Branch protection) describes the temporary administrator switch; ask the user before touching it.

### 8. Back-merge `master` into `develop`

So both branches share the release merge commit:

```powershell
git checkout develop
git pull --ff-only origin develop
git merge --ff-only origin/master
git push origin develop
```

If `develop` moved during the release, drop `--ff-only` (a merge commit). Confirm `git status` is clean, surface the GitHub release URL, and stay on `develop`. Remind the user that after installing, the shop runs *Comprobar tras actualizar* (smoke test part 2).

---

## Hotfix (a fix for the released version)

When `develop` holds unreleased work, a fix for the released version ships from `hotfix/X.Y` (X.Y = the hotfix version, higher than the latest release). Same preconditions 2-5.

1. `git checkout master && git pull --ff-only origin master && git checkout -b hotfix/X.Y`.
2. Fix the root cause with a regression test that fails without the fix (`/debugging`); run the affected suites locally. Bump `CMakeLists.txt`, add one `X.Y` bullet to both notes files, commit (`release X.Y - <fix>`). Update the docs the fix touches.
3. `git push -u origin hotfix/X.Y`, then `gh pr create --base master --head hotfix/X.Y --title "Release X.Y"`. In parallel: CI checks, a scoped `/code-review` of the (small) diff, and `verifactu-compliance-auditor` only if the fix touches invoicing, numbering or the QR.
4. Hand the merge to the user as in step 6: `gh pr merge <PR#> --auto --merge --delete-branch` (the hotfix branch may be deleted; it is not `develop`). The push to `master` publishes; watch it as in step 7.
5. Bring the fix into `develop` (it can conflict with newer work): `git checkout develop && git pull --ff-only origin develop && git merge origin/master -m "Merge master (hotfix X.Y) into develop" && git push origin develop`. The next release from `develop` must use a higher version than the hotfix.

---

## Rules

- A last-minute fix goes on `develop` (or `hotfix/X.Y`) and the PR picks it up; `master` is protected and only moves by the merge the user runs in step 6.
- `--delete-branch` is for `hotfix/X.Y` and short-lived branches only, because on the release PR it would delete `develop`.
- One release at a time. If two unrelated changesets are sitting on `develop`, ask the user whether to split them into two releases or bundle.
- Stop on the first failure (build error, missing doc, dirty tree, tag conflict), surface it and wait, because the merge commit becomes public and can only be fixed forward.
- English in `releases_notes.txt`, Spanish in `releases_notes_es.txt` (English everywhere else in the repo), same versions in both (`test_appsettings` enforces it), both UTF-8 with BOM. Inno Setup, the in-app notes, the updater dialog and the GitHub release (both languages) surface them to end users — keep them customer-readable, not changelog jargon.

---

## When NOT to use this skill

- Just bumping `CMakeLists.txt` — that's part of release, but if the user only wants the bump (not the PR/merge/publish), do that one step.
- "Release notes" updates without an actual release — just edit `releases_notes.txt` and `releases_notes_es.txt` directly.
