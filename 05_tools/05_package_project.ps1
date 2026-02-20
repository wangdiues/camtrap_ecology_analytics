$ErrorActionPreference = "Stop"

if (-not (Get-Command Rscript -ErrorAction SilentlyContinue)) {
  Write-Error "Rscript not found in PATH."
}

Write-Host "Running repository tests..."
Rscript tests/testthat.R

Write-Host "Pipeline metadata check..."
if (-not (Test-Path "src/pipelines/_targets.R")) {
  throw "Missing src/pipelines/_targets.R"
}

Write-Host "Package project checks complete."
