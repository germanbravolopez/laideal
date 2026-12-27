# AI Agent Instructions - La Ideal

Read this first. It is the briefing; each row links to the detail.

## The project

A Windows desktop app for a dry-cleaning and laundry shop: C++17, Qt 6.4.3 (MinGW), SQLite, CMake. It manages tickets, garments, clients, accounting, invoices and printing, and sends every paid invoice to AEAT (Verifactu, Spanish digital invoicing). Settings live in `~/.laideal_settings.json` (`AppSettings`), including the database path.

Release-gating issues: none; the full list is in [progress_tracker.md](progress_tracker.md).

## Build, test, release

Commands: [README](../README.md#build) (`.\make build`, `.\make test`, `.\make regression`). Workflow, branches and release: [CONTRIBUTING.md](../CONTRIBUTING.md). Building needs the toolchain on `PATH` (PowerShell); `make.ps1` sets it.

## Documentation map

| Document | Owns |
|----------|------|
| [../README.md](../README.md) | What the project is, requirements, build / test commands, configuration keys, layout |
| [../CONTRIBUTING.md](../CONTRIBUTING.md) | Workflow, branching, commits, release procedure |
| [INDEX.md](INDEX.md) | Where to find any file, concept or topic |
| [architecture.md](architecture.md) | Modules and dependencies, data flows, database schema |
| [modules/](modules/) | One reference page per module; Verifactu in [modules/verifactu/](modules/verifactu/README.md) |
| [testing/](testing/README.md) | How to run and write tests, every suite, the e2e bench, UI smoke, manual checklist |
| [progress_tracker.md](progress_tracker.md) | Current status, open issues, backlog |
| [completed_milestones.md](completed_milestones.md) | Finished work, newest first (older in the archive) |
| [reviews/](reviews/) | Review reports kept for reference |

## Workflows and review

Repeatable workflows are skills in `.claude/skills/<name>/SKILL.md` and specialist reviewers are subagents in `.claude/agents/`; [INDEX.md](INDEX.md#skills-and-subagents) lists them. Claude Code loads them itself; another agent can follow a `SKILL.md` as a checklist.

- The Verifactu compliance review (`verifactu-compliance-auditor`) runs once per release, on everything since the previous one ([CONTRIBUTING.md](../CONTRIBUTING.md#release-xy), step 2), not on each change. A change touching invoices, numbering, estado or the printed QR says so in its milestone entry.
- Agents do not merge pull requests, publish releases or push tags: a merge into `master` publishes to the shop and cannot be undone. With the checks green, hand the maintainer the exact `gh pr merge` command (Claude Code enforces this in `.claude/settings.json`).
- Tests and tools talk to the fake Verifactu / AEAT servers; a run against AEAT with the issuer's certificate (`.\make aeat-real`) is the maintainer's.

## Obligations

1. After every code change, build and run every suite until green (`.\make test`; Claude Code: `/verify`), then update the docs per `/update-docs`: tracker, then a milestone entry at the top of `completed_milestones.md`.
2. One owner per topic: link instead of repeating. Keep the size limits in `/update-docs`.
3. English only, no emojis, no shop data (names, NIFs, phones, real ticket numbers).
4. Reference documents describe the code as it is; history goes to `completed_milestones.md`.
5. Never delete milestone entries; old ones move to the archive.
6. Follow `/coding-guidelines` for code.

## Business rules to know

- A ticket (recibo) is one client visit: N garment rows in `ingresos` sharing one `n_recibo`.
- Services: "Limp." (cleaning) and "Plan." (ironing), each with a price per garment. `size` multiplies the unit price (rugs by m2).
- Quarter lock: a row whose date is in a closed quarter cannot be added or changed. The closes are in `accounting_closures`.
- A paid ticket is an invoice sent to AEAT at once: ticket save, payment in `PayDialog` / `RecogPrendas`, `AddGarment`, and the Anular / Rectificar dialogs. Its state is `verifactu_estado` ([architecture.md](architecture.md#database-schema)).
- `ingresos` rows are not edited or deleted from the list view; changes go through the pickup panel and the cancel, void and rectify dialogs so AEAT, the hash chain and the quarter lock stay in step.
- The sales invoice is built from the `ingresos` rows. The Facturas form is the supplier-invoice form and stores in `gastos`.
