param(
    [string]$SourceZip,
    [string]$OutputZip
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$packageRoot = Split-Path -Parent $PSScriptRoot
$manifestPath = Join-Path $packageRoot 'changes.json'
$langRoot = Join-Path $packageRoot 'shaders\lang'
if (-not (Test-Path -LiteralPath $manifestPath)) {
    $manifestPath = Join-Path $packageRoot 'patches\optimized\changes.json'
    $langRoot = Join-Path $packageRoot 'patches\optimized\shaders\lang'
}
function Get-TextHash([string]$Text) {
    $hash = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($hash.ComputeHash([Text.Encoding]::UTF8.GetBytes($Text)))).Replace('-', '').ToLowerInvariant() }
    finally { $hash.Dispose() }
}
if (-not $SourceZip) {
    Add-Type -AssemblyName System.Windows.Forms
    $dialog = New-Object Windows.Forms.OpenFileDialog
    $dialog.Title = '选择从官网下载的 BSL 10.1.10 原版 ZIP'
    $dialog.Filter = 'BSL 光影 ZIP (*.zip)|*.zip'
    if ($dialog.ShowDialog() -ne [Windows.Forms.DialogResult]::OK) { Write-Host '已取消。'; exit 0 }
    $SourceZip = $dialog.FileName
    $dialog.Dispose()
}
$SourceZip = (Resolve-Path -LiteralPath $SourceZip).Path
if (-not $OutputZip) {
    $OutputZip = Join-Path (Split-Path -Parent $SourceZip) 'BSL_v10.1.10_zhCN_1070Ti-r2.zip'
}
$OutputZip = [IO.Path]::GetFullPath($OutputZip)
if ([string]::Equals($SourceZip, $OutputZip, [StringComparison]::OrdinalIgnoreCase)) { throw '输出路径不能与原版 ZIP 相同。' }
if (Test-Path -LiteralPath $OutputZip) { throw "输出文件已存在，请先改名保存或指定新的输出路径：$OutputZip" }
if (-not (Test-Path -LiteralPath (Split-Path -Parent $OutputZip) -PathType Container)) { throw '输出目录不存在。' }
$manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
if ($manifest.format -ne 1 -or $manifest.base_version -ne '10.1.10') { throw '补丁清单格式或基础版本不正确。' }
# Never unpack a shader archive into the filesystem. ZIP paths must use '/' even on Windows.
$utf8 = New-Object Text.UTF8Encoding($false, $true)
$langPath = 'shaders/lang/zh_CN.lang'
$langBytes = [IO.File]::ReadAllBytes((Join-Path $langRoot 'zh_CN.lang'))
$required = @('shaders/shaders.properties', 'shaders/world0/gbuffers_terrain.vsh', 'shaders/world0/gbuffers_terrain.fsh')
$staged = Join-Path (Split-Path -Parent $OutputZip) ('.bsl-' + [Guid]::NewGuid().ToString('N') + '.tmp')
$stagedCreated = $false
try {
    $source = [IO.Compression.ZipFile]::OpenRead($SourceZip)
    try {
        $entries = [Collections.Generic.Dictionary[string,IO.Compression.ZipArchiveEntry]]::new([StringComparer]::Ordinal)
        $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        foreach ($entry in $source.Entries) {
            $name = $entry.FullName
            if ($name -match '\\|:|^/|//|(?:^|/)\.{1,2}(?:/|$)' -or -not $seen.Add($name.TrimEnd('/'))) {
                throw "原包包含无效或重复的 ZIP 路径：$name"
            }
            $entries.Add($name, $entry)
        }
        foreach ($name in $required) {
            if (-not $entries.ContainsKey($name)) { throw "没有找到 $name。请选择官方完整光影 ZIP，不要选补丁 ZIP。" }
        }

        # Match and replace upstream files by exact archive path.
        $changes = [Collections.Generic.Dictionary[string,byte[]]]::new([StringComparer]::Ordinal)
        foreach ($file in $manifest.files) {
            $name = 'shaders/' + $file.path
            if (-not $entries.ContainsKey($name)) { throw "原包缺少文件：$name" }
            $reader = New-Object IO.StreamReader($entries[$name].Open(), $utf8, $true)
            try { $base = $reader.ReadToEnd().Replace("`r`n", "`n").Replace("`r", "`n") } finally { $reader.Dispose() }
            if ((Get-TextHash $base) -ne $file.base_sha256) {
                throw "基础文件不匹配：$name。请重新下载官方 BSL 10.1.10 原版。"
            }
            $lines = New-Object 'Collections.Generic.List[string]'
            $lines.AddRange([string[]]$base.Split([char]10))
            $ops = @($file.ops)
            for ($i = $ops.Count - 1; $i -ge 0; $i--) {
                $op = $ops[$i]
                $lines.RemoveRange([int]$op.start, [int]$op.end - [int]$op.start)
                $lines.InsertRange([int]$op.start, [string[]]@($op.lines))
            }
            $result = [string]::Join("`n", $lines.ToArray())
            if ((Get-TextHash $result) -ne $file.patched_sha256) { throw "生成结果校验失败：$name" }
            $changes.Add($name, $utf8.GetBytes($result))
        }
        $out = [IO.File]::Open($staged, [IO.FileMode]::CreateNew)
        $stagedCreated = $true
        try {
            $target = [IO.Compression.ZipArchive]::new($out, [IO.Compression.ZipArchiveMode]::Create, $true)
            try {
                foreach ($entry in $source.Entries) {
                    $name = $entry.FullName
                    if ([string]::Equals($name, $langPath, [StringComparison]::OrdinalIgnoreCase)) { continue }
                    $copy = $target.CreateEntry($name, [IO.Compression.CompressionLevel]::Optimal)
                    if ($name.EndsWith('/')) { continue }
                    $writer = $copy.Open()
                    try {
                        if ($changes.ContainsKey($name)) {
                            $data = $changes[$name]
                            $writer.Write($data, 0, $data.Length)
                        } else {
                            $reader = $entry.Open()
                            try { $reader.CopyTo($writer) } finally { $reader.Dispose() }
                        }
                    } finally { $writer.Dispose() }
                }
                # Iris normalizes locale case; keep the canonical BSL/OptiFine legacy spelling.
                $writer = $target.CreateEntry($langPath, [IO.Compression.CompressionLevel]::Optimal).Open()
                try { $writer.Write($langBytes, 0, $langBytes.Length) } finally { $writer.Dispose() }
            } finally { $target.Dispose() }
        } finally { $out.Dispose() }
    } finally { $source.Dispose() }

    # Reopen the serialized ZIP before announcing success. Move without overwriting an existing output.
    $check = [IO.Compression.ZipFile]::OpenRead($staged)
    try {
        foreach ($entry in $check.Entries) {
            if ($entry.FullName.Contains('\')) { throw '生成的 ZIP 使用了错误的路径分隔符。' }
        }
        $changes.Add($langPath, $langBytes)
        $sha = [Security.Cryptography.SHA256]::Create()
        try {
            foreach ($name in $changes.Keys) {
                $entry = $check.GetEntry($name)
                if ($null -eq $entry) { throw "生成的 ZIP 缺少：$name" }
                $reader = $entry.Open()
                try { $actual = [BitConverter]::ToString($sha.ComputeHash($reader)) } finally { $reader.Dispose() }
                if ($actual -ne [BitConverter]::ToString($sha.ComputeHash($changes[$name]))) { throw "生成的 ZIP 内容校验失败：$name" }
            }
        } finally { $sha.Dispose() }
        foreach ($name in $required) {
            if ($null -eq $check.GetEntry($name)) { throw "生成的 ZIP 缺少：$name" }
        }
    } finally { $check.Dispose() }
    [IO.File]::Move($staged, $OutputZip)
    $stagedCreated = $false
    Write-Host '已生成汉化优化光影包：' -ForegroundColor Green
    Write-Host $OutputZip
    Write-Host '原版 ZIP 保留不变。请把上面输出的 ZIP 放进游戏实例的 shaderpacks，点应用。'
} finally {
    if ($stagedCreated) { [IO.File]::Delete($staged) }
}
