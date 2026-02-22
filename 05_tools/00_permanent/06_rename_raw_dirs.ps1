# 06_rename_raw_dirs.ps1
# Renames station dirs + species subdirs in 02_data/04_raw/images/
# Convention: spaces→underscores, UPPERCASE→lowercase, double-underscore→single
# Fixes known typos and run-on names.
# Logs all renames to 07_reports/audit/rename_log_<date>.csv
# Idempotent: skips if target name already exists.
#
# USAGE (run from repo root in PowerShell):
#   .\05_tools\00_permanent\06_rename_raw_dirs.ps1
# Review the generated rename_log CSV before committing.
# DO NOT run this script on the CI runner — raw images are not committed.

[CmdletBinding(SupportsShouldProcess)]
param()

$root   = "02_data\04_raw\images"
$logDir = "07_reports\audit"
$date   = Get-Date -Format "yyyy-MM-dd"
$logPath = "$logDir\rename_log_$date.csv"

if (-not (Test-Path $root)) {
    Write-Warning "Image root not found: $root — nothing to rename."
    exit 0
}

New-Item -ItemType Directory -Path $logDir -Force | Out-Null

# CSV header
"old_path,new_path,status" | Out-File -FilePath $logPath -Encoding UTF8

function Normalize-Name {
    param([string]$name)
    $n = $name.ToLower()
    $n = $n -replace ' ', '_'
    # Fix known typos
    $n = $n -replace 'procupine', 'porcupine'
    $n = $n -replace '\bguar\b', 'gaur'
    $n = $n -replace 'veichle', 'vehicle'
    $n = $n -replace 'crap_eating', 'crab_eating'
    # Fix run-on station names
    $n = $n -replace 'kukulungleft',  'kukulung_left'
    $n = $n -replace 'kukulungright', 'kukulung_right'
    $n = $n -replace 'rabangbase',    'rabang_base'
    # Collapse double-underscores
    $n = $n -replace '__+', '_'
    # Strip trailing underscores
    $n = $n.TrimEnd('_')
    return $n
}

function Rename-Item-Safe {
    param([string]$oldPath)
    $parent   = Split-Path $oldPath -Parent
    $oldName  = Split-Path $oldPath -Leaf
    $newName  = Normalize-Name $oldName
    $newPath  = Join-Path $parent $newName

    if ($newName -eq $oldName) {
        return  # already correct
    }

    if (Test-Path $newPath) {
        "$oldPath,$newPath,skipped_target_exists" | Out-File -FilePath $logPath -Encoding UTF8 -Append
        Write-Verbose "SKIP (target exists): $oldName → $newName"
        return
    }

    if ($PSCmdlet.ShouldProcess($oldPath, "Rename to $newPath")) {
        Rename-Item -Path $oldPath -NewName $newName
        "$oldPath,$newPath,renamed" | Out-File -FilePath $logPath -Encoding UTF8 -Append
        Write-Host "RENAMED: $oldName → $newName"
    }
}

# Process station dirs first (depth 1), then species subdirs (depth 2).
# Depth-first traversal ensures we rename parents before children so paths remain valid.
$stations = Get-ChildItem -Path $root -Directory
foreach ($station in $stations) {
    $species = Get-ChildItem -Path $station.FullName -Directory
    foreach ($sp in $species) {
        Rename-Item-Safe $sp.FullName
    }
    Rename-Item-Safe $station.FullName
}

Write-Host "`nRename log written to: $logPath"
