# E-555 V8C installer fix: validate token dictionaries separately.
$ErrorActionPreference = 'Stop'
$project = $PSScriptRoot
if (!(Test-Path (Join-Path $project 'pubspec.yaml'))) { throw 'Copy this script into the E-555 project root first.' }
if (!(Select-String -Path (Join-Path $project 'pubspec.yaml') -Pattern '^name: e_555_manual\s*$' -Quiet)) { throw 'Wrong project folder.' }
if (!(Select-String -Path (Join-Path $project 'pubspec.yaml') -Pattern 'assets/offline_voice_ms/' -Quiet)) { throw 'Install V8C pubspec.yaml first.' }
$dest = Join-Path $project 'assets\offline_voice_ms'
New-Item -ItemType Directory -Force -Path $dest | Out-Null
$repo = 'https://huggingface.co/Scicom-intl/Tiny-Malaysian-STT-Transducer/resolve/main'
# Filenames and directories are from the model publisher's example.
# Download with HTTPS and check nonempty model-sized content (not cryptographic verification).
$models = @()
foreach ($pass in @('live', 'final')) {
    $prefix = $repo
    if ($pass -eq 'live') { $prefix = "$repo/streaming/640ms" }
    foreach ($name in @('encoder.int8.onnx','decoder.int8.onnx','joiner.int8.onnx','tokens.txt')) {
        $min = 1024
        if ($name -eq 'encoder.int8.onnx') { $min = 1000000 }
        $models += @{ Name="$pass-$name"; URL="$prefix/$name"; Min=$min; Max=100000000 }
    }
}
function Test-Model($path, $model) {
    if (!(Test-Path -LiteralPath $path -PathType Leaf)) { return $false }
    $size = (Get-Item -LiteralPath $path).Length
    if ($size -lt $model.Min -or $size -gt $model.Max) { return $false }
    # Token dictionaries legitimately contain angle-bracket tokens, e.g. <blk>.
    # Validate the token-ID format rather than using the binary model check.
    if ($model.Name -like '*-tokens.txt') {
        $lines = @(Get-Content -LiteralPath $path -Encoding UTF8 | Where-Object { $_.Trim().Length -gt 0 })
        if ($lines.Count -lt 100) { return $false }
        $ids = New-Object 'System.Collections.Generic.HashSet[int]'
        foreach ($line in $lines) {
            if ($line -notmatch '^.+\s+([0-9]+)\s*$') { return $false }
            $id = 0
            if (![int]::TryParse($Matches[1], [ref]$id)) { return $false }
            if (!$ids.Add($id)) { return $false }
        }
        return $true
    }
    $file = [System.IO.File]::OpenRead($path)
    try {
        $buf = New-Object byte[] 128
        $n = $file.Read($buf,0,$buf.Length)
        $head = [Text.Encoding]::ASCII.GetString($buf,0,$n)
        if ($head -match '^(\s*<|version https://git-lfs|\s*\{)') { return $false }
    } finally { $file.Dispose() }
    return $true
}
foreach ($model in $models) {
    $target = Join-Path $dest $model.Name
    if (Test-Model $target $model) { Write-Host "OK (already present): $($model.Name)"; continue }
    $temp = "$target.part"
    Write-Host "Downloading: $($model.Name)"
    & curl.exe --fail --location --retry 3 --output $temp $model.URL
    if ($LASTEXITCODE -ne 0 -or !(Test-Model $temp $model)) {
        Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
        throw "Download or format check failed: $($model.Name). Check the model repository and internet connection."
    }
    Move-Item -LiteralPath $temp -Destination $target -Force
    Write-Host "OK: $($model.Name)"
}
Get-ChildItem -LiteralPath $dest -File | Select-Object Name, Length
Write-Host 'E-555 MALAYSIAN STREAMING MODELS READY' -ForegroundColor Green
