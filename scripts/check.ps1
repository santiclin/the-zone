# Полная проверка: sourcemap -> параллельно типы сервера, типы клиента, юнит-тесты, сборка .rbxl, линтер, форматтер
# Запуск из корня репозитория:  powershell -File scripts/check.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$tools = Join-Path $root '.tools'
$logs = Join-Path $root 'build/logs'
New-Item -ItemType Directory -Force $logs | Out-Null

& "$tools\rojo.exe" sourcemap default.project.json --output sourcemap.json --include-non-scripts | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'sourcemap failed' }

$lsp = @('analyze', '--platform=roblox', '--sourcemap=sourcemap.json', '--definitions=@roblox=.tools/globalTypes.d.luau', '--no-strict-dm-types')
$jobs = @(
    @{ Name = 'types-server'; Exe = 'luau-lsp.exe'; Args = $lsp + @('ServerScriptService/ZoneServer', 'ServerStorage/ZoneServer', 'ReplicatedStorage/Zone/Shared') },
    @{ Name = 'types-client'; Exe = 'luau-lsp.exe'; Args = $lsp + @('ReplicatedStorage/Zone/Client', 'StarterPlayer/StarterPlayerScripts/ZoneClient', 'ReplicatedFirst/ZoneLoading') },
    @{ Name = 'build'; Exe = 'rojo.exe'; Args = @('build', 'default.project.json', '--output', 'build/TheZone.rbxl') }
)
# Тесты не зависят друг от друга: четыре части идут одновременно, крупные файлы раскладываются поровну
$specs = @(Get-ChildItem tests -Filter '*.spec.luau' | Sort-Object Length -Descending | ForEach-Object { $_.Name -replace '\.spec\.luau$', '' })
foreach ($k in 0..3) {
    $part = @(for ($i = $k; $i -lt $specs.Count; $i += 4) { $specs[$i] })
    $jobs += @{ Name = "tests-$($k + 1)"; Exe = 'lune.exe'; Args = @('run', 'tests/run.luau', '--') + $part }
}
# Линтер и форматтер ставятся вручную: https://github.com/Kampfkarren/selene, https://github.com/JohnnyMorganz/StyLua
$extra = @(
    @{ Name = 'lint'; Exe = 'selene.exe'; Args = @('--display-style', 'quiet', 'ServerScriptService', 'ServerStorage', 'ReplicatedStorage', 'ReplicatedFirst', 'StarterPlayer') },
    @{ Name = 'format'; Exe = 'stylua.exe'; Args = @('--check', '--output-format', 'Summary', 'ServerScriptService/ZoneServer', 'ServerStorage/ZoneServer', 'ReplicatedStorage/Zone/Shared', 'ReplicatedFirst', 'tests') }
)
foreach ($j in $extra) {
    if (Test-Path (Join-Path $tools $j.Exe)) { $jobs += $j } else { Write-Host "== $($j.Name): нет .tools/$($j.Exe), пропущено" -ForegroundColor Yellow }
}
foreach ($j in $jobs) {
    $j.Out = Join-Path $logs "$($j.Name).out.log"
    $j.Err = Join-Path $logs "$($j.Name).err.log"
    $j.Process = Start-Process -FilePath (Join-Path $tools $j.Exe) -ArgumentList $j.Args -WorkingDirectory $root `
        -NoNewWindow -PassThru -RedirectStandardOutput $j.Out -RedirectStandardError $j.Err
    $null = $j.Process.Handle # иначе ExitCode недоступен после завершения
}

$failed = $false
foreach ($j in $jobs) {
    $j.Process.WaitForExit()
    $ok = $j.Process.ExitCode -eq 0
    Write-Host "== $($j.Name): $(if ($ok) { 'ok' } else { 'FAILED' })" -ForegroundColor $(if ($ok) { 'Cyan' } else { 'Red' })
    if (-not $ok -or $j.Name -like 'tests-*') { Get-Content -Encoding UTF8 $j.Out, $j.Err }
    if (-not $ok) { $failed = $true }
}
if ($failed) { exit 1 }
Write-Host 'ALL CHECKS PASSED' -ForegroundColor Green
