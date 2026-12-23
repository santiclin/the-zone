# Полная проверка серверной части: sourcemap -> типы (strict) -> юнит-тесты -> сборка .rbxl
# Запуск из корня репозитория:  powershell -File scripts/check.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$tools = Join-Path $root '.tools'
$failed = $false

Write-Host '== rojo sourcemap' -ForegroundColor Cyan
& "$tools\rojo.exe" sourcemap default.project.json --output sourcemap.json --include-non-scripts | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'sourcemap failed' }

Write-Host '== luau-lsp analyze (strict)' -ForegroundColor Cyan
$paths = @('ServerScriptService/ZoneServer', 'ServerStorage/ZoneServer', 'ReplicatedStorage/Zone/Shared')
& "$tools\luau-lsp.exe" analyze --platform=roblox --sourcemap=sourcemap.json "--definitions=@roblox=$tools\globalTypes.d.luau" --no-strict-dm-types @paths
if ($LASTEXITCODE -ne 0) { $failed = $true; Write-Host 'type check FAILED' -ForegroundColor Red }

Write-Host '== unit tests (lune)' -ForegroundColor Cyan
& "$tools\lune.exe" run tests/run.luau
if ($LASTEXITCODE -ne 0) { $failed = $true; Write-Host 'tests FAILED' -ForegroundColor Red }

Write-Host '== rojo build' -ForegroundColor Cyan
New-Item -ItemType Directory -Force build | Out-Null
& "$tools\rojo.exe" build default.project.json --output build/TheZone.rbxl
if ($LASTEXITCODE -ne 0) { $failed = $true; Write-Host 'build FAILED' -ForegroundColor Red }

if ($failed) { exit 1 }
Write-Host 'ALL CHECKS PASSED' -ForegroundColor Green
