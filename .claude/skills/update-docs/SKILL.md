---
name: update-docs
description: Checklist to keep the La Ideal docs current - progress_tracker.md status and open issues, completed_milestones.md entries and release sections, ai_agent_instructions.md, architecture.md, module docs, INDEX.md, README.md, size limits. Use after any feature, fix, refactor or new insight about the codebase, before committing.
---

# /update-docs — Update Project Documentation

Run this after every feature implementation, bug fix, refactor, or whenever you gain a new insight about the project. Good documentation saves the next agent time.

## What to update (checklist, in order of importance)

### 1. `docs/progress_tracker.md` + `docs/completed_milestones.md` — always update these
The tracker holds only **Current Status** and the two lists (Open Issues / Backlog). Finished work goes to `docs/completed_milestones.md`.
- Add a milestone entry at the **top** of `docs/completed_milestones.md`
- Format: `- [x] **Title**: what was done, why, key files.`
- Sections are `### Post-<X.Y> development — <Month Year>`, where `X.Y` is the latest release that had already shipped. If "Latest release" in Current Status is newer than the top section's `X.Y`, start a new section at the top instead of appending, so work does not pile up under a stale heading.
- If an open issue was fixed, remove it from the tracker's "Open Issues" (the milestone entry records it)
- If a task is newly discovered, add it to the appropriate section
- Keep "Open Issues" a real to-do list: if an item is consciously parked because the effort outweighs the value (or it waits on an external trigger), put it in the **Backlog (deferred — low value / not currently planned)** table, not in Open. Don't delete it — parking ≠ done.
- Milestones older than ~6 months with no further action: move to the Archive section of `completed_milestones.md`
- Current Status → "Latest release" describes only the latest release (what it ships, headline changes, tag link), with no "Previous: X.Y" trailer, so it does not grow every cycle; the history is in `releases_notes.txt` and `completed_milestones.md`.

### 2. `docs/ai_agent_instructions.md` — update when the business rules or agent obligations changed
- It holds the briefing any agent (not only Claude) reads first: the project in one paragraph, the business rules and the obligations. File locations belong in `docs/INDEX.md`, skills and subagents in `.claude/`, so do not list them there
- Keep it short (size limit below); move anything non-critical to `architecture.md`

### 3. `docs/architecture.md` — update when structure or data model changed
- Update module overview or module details for any changed module
- Update DB schema if you ran ALTER TABLE or created new tables
- Update Known Issues: mark fixed items, add new ones
- Update data flow if the save or print flow changed

### 4. `docs/INDEX.md` — update when files or concepts were added
- Add new source files to the Source Files table
- Add new docs to the Documentation Files table
- Add new concepts or terms to the Glossary
- Add topic→file entries for new features

### 5. `docs/modules/<name>/` — update when working on a specific module
- If the module has a dedicated docs folder, update its `README.md`
- For Verifactu: update `docs/modules/verifactu/RESUMEN_IMPLEMENTACION.md` if architecture changed
- If creating a new module folder, follow the structure in `docs/modules/verifactu/`

### 6. `docs/README.md` — update when new doc files are added
- Add the new file to the navigation table under the right section

### 7. `README.md` (repo root) — update when user-visible behaviour, build, or workflow changed
- Update the Features list if a user-visible feature was added/removed/renamed
- Update Requirements / Build / Configuration if the toolchain, build commands, or settings keys changed
- Development workflow and Release procedure live in `CONTRIBUTING.md`: update it if the branching, merge, tag, or release-pipeline steps changed
- Skip if the change is purely internal (refactor, docs-only, bug fix with no behaviour change)

### 8. `releases_notes.txt` / `releases_notes_es.txt` — only when shipping a release
- Edited only in the `release X.Y` commit (see `/release`), because the shop sees these files in the installer, the app and the updater; in-progress work gets no entry

---

## Document size limits

| File | Soft limit | What to do when exceeded |
|------|-----------|--------------------------|
| `docs/ai_agent_instructions.md` | 150 lines | Move details to `architecture.md` |
| `docs/architecture.md` | 350 lines | Move module section to `docs/modules/<name>/architecture.md` |
| `docs/progress_tracker.md` | 150 lines | Only current status + open items belong here; finished work goes to `completed_milestones.md` |
| `docs/completed_milestones.md` | no limit | History file; move entries older than ~6 months to its Archive section |
| `docs/INDEX.md` | 200 lines | Split into `docs/INDEX-<domain>.md` |
| Any module doc (`docs/modules/`) | 400 lines per file | Split by topic (API ref, implementation guide, examples) |

---

## Rules

- English only in all documentation.
- Link instead of copying, so a fact has one place to update.
- Most important content in the first 100 lines of any document.
- Move old milestone entries to the Archive section rather than deleting them; they are the project history.
- Document anything non-obvious you discovered about the codebase.
- When adding a new doc file, register it in `docs/INDEX.md` and `docs/README.md`
- Skills live in `.claude/skills/<name>/SKILL.md` and subagents in `.claude/agents/` — register new ones in `docs/INDEX.md` (see `/update-skills`)
- No emojis in titles or elsewhere.
