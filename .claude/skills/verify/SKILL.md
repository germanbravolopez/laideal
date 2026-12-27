---
name: verify
description: Build La Ideal and run its test suites, reporting only what fails. Use after changing code, CMake files or tests, before saying the work is done or committing, and when the Stop hook says src/ or tests/ changed after the last ctest run.
---

# /verify — Build and Test Before Calling It Done

A change is done when it builds and every suite passes; CI and the release refuse a red suite, so a failure found here is cheaper than one found on the pull request.

## Steps

1. While iterating, run only the suites the diff touches, in the PowerShell tool:

   ```powershell
   .\make test -Filter '<regex>'
   ```

   The suite names are the `add_test(NAME ...)` entries in `tests/CMakeLists.txt` (`sql_lite`, `contabilidad`, `aeat_.*`, `e2e_app`, ...); `docs/testing/unit_suites.md` says what each covers. Changes in `src/verifactu/` or the save / payment / cancel paths also run `e2e_.*`.

2. Before saying the work is done, run everything:

   ```powershell
   scripts\check.ps1          # build + every suite, stops at the first failure
   scripts\check.ps1 -Docs    # also mkdocs build, when docs/ or mkdocs.yml changed
   ```

3. Report only failures: the failing step or suite, the assertion and the file:line. When everything passes, one line (`ctest: 100% tests passed, N tests`) is enough.

## Notes

- `aeat_xsd` is skipped without Python `lxml` (`python -m pip install lxml`); say so when it was skipped and the diff touched the direct AEAT client.
- `Permission denied` linking `laideal.exe` means the app is running; ask the user to close it rather than retrying.
- A change to a window or a flow the shop clicks through is not covered by `ctest` alone. The UI smoke test is `.\make ui-smoke` (about 4 minutes, it takes the mouse and keyboard, so ask the user first) or CI's `ui-smoke` job (`gh workflow run ci.yml --ref <branch>`); see `docs/testing/ui_smoke.md`. What only a person can see goes in part 1 of `docs/testing/smoke_test.md`.
- A failing test is fixed in the code, or in the test when its expectation was wrong (say which). Skipping or loosening a test to get green hides the regression it guards.
