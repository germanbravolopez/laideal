# .claude/hooks/stop-verify.ps1 - Stop hook (configured in .claude/settings.json).
# A reminder, not a build: when src/ or tests/ have uncommitted changes newer than the last
# ctest run (build\Testing\Temporary\LastTest.log), it keeps Claude going (exit 2, message on
# stderr) so it runs /verify. Otherwise, or on any doubt, it lets Claude stop (exit 0).
# tests/ui/ is left out: those are the Python UI scripts, which ctest does not run.

$ErrorActionPreference = 'SilentlyContinue'

try {
    $hookInput = [Console]::In.ReadToEnd() | ConvertFrom-Json
} catch {
    exit 0
}
# Already continuing because of a stop hook: let it stop, so the reminder never loops.
if ($null -eq $hookInput -or $hookInput.stop_hook_active -eq $true) { exit 0 }

$root = $env:CLAUDE_PROJECT_DIR
if (-not $root) { $root = (Get-Location).Path }

try {
    # -z: NUL-separated, paths unquoted; a rename or copy is followed by an entry with its old path.
    $raw = (& git -C $root status --porcelain -z --untracked-files=all -- src tests) -join ''
} catch {
    exit 0
}
if ($LASTEXITCODE -ne 0 -or -not $raw) { exit 0 }

$entries = $raw -split "`0"
$newest = [datetime]::MinValue
for ($i = 0; $i -lt $entries.Count; $i++) {
    $entry = $entries[$i]
    if ($entry.Length -lt 4) { continue }
    $state = $entry.Substring(0, 2)
    $path = $entry.Substring(3)
    if ($state[0] -eq 'R' -or $state[0] -eq 'C') { $i++ }
    if ($path -like 'tests/ui/*') { continue }
    $full = Join-Path $root $path
    # Deleted files have no time to compare; the rest of the change still counts.
    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) { continue }
    $time = (Get-Item -LiteralPath $full).LastWriteTimeUtc
    if ($time -gt $newest) { $newest = $time }
}
if ($newest -eq [datetime]::MinValue) { exit 0 }

$lastTest = Join-Path $root 'build\Testing\Temporary\LastTest.log'
if (Test-Path -LiteralPath $lastTest -PathType Leaf) {
    if ((Get-Item -LiteralPath $lastTest).LastWriteTimeUtc -gt $newest) { exit 0 }
}

[Console]::Error.WriteLine('src/ or tests/ changed after the last ctest run. Run /verify (scripts\check.ps1) before reporting the work as done, or say why it is not needed (for example, the change is not finished yet).')
exit 2
