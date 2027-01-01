param(
    [Parameter(Mandatory = $true)][string]$InstallDir,
    [string]$OutZip = (Join-Path $PWD 'epl-env.zip')
)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $InstallDir)) { throw "安装目录不存在: $InstallDir" }
if (-not (Test-Path -LiteralPath (Join-Path $InstallDir 'e.exe'))) {
    throw "$InstallDir 里没有 e.exe，选错目录了？"
}

$stage = Join-Path $env:TEMP ("epl-stage-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
$root = Join-Path $stage 'root'
New-Item -ItemType Directory -Force -Path $root | Out-Null

# 收录：编译器 / 链接器 / 支持库 / 配置
$includeExt = @('.exe', '.dll', '.fne', '.fnr', '.lib', '.npk', '.ini', '.dat', '.cfg')
# .lib 必收：static_lib 下全是 .lib（ExuiKrnln_static.lib / krnln_static.lib 等），
# 漏了会把整个 static_lib 目录跳过，静态编译直接报找不到库
$skipDirName = @('例程', '教程', '帮助', 'Help', 'Samples', 'Samples2', 'Docs', 'Doc',
    'Templates', '皮肤示例', 'video', 'images', 'img', '.git', '__pycache__')

$copied = 0
$bytes = 0
Get-ChildItem -LiteralPath $InstallDir -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
    $rel = $_.FullName.Substring($InstallDir.Length).TrimStart('\')
    $parts = $rel -split '\\'
    if ($parts | Where-Object { $skipDirName -contains $_ }) { return }
    if ($includeExt -notcontains $_.Extension.ToLower()) { return }
    # 跳过明显无关的大文件（示例 exe、演示素材）
    if ($_.Length -gt 60MB) { return }

    $dest = Join-Path $root $rel
    $destDir = Split-Path -Parent $dest
    if (-not (Test-Path -LiteralPath $destDir)) { New-Item -ItemType Directory -Force -Path $destDir | Out-Null }
    Copy-Item -LiteralPath $_.FullName -Destination $dest -Force
    $script:copied++
    $script:bytes += $_.Length
}

Write-Output "收录文件: $copied 个，合计 $([math]::Round($bytes/1MB,1)) MB"

# 关键文件自检
$must = @('e.exe', 'lib')
foreach ($m in $must) {
    $p = Join-Path $root $m
    if (Test-Path -LiteralPath $p) { Write-Output "OK   $m" } else { Write-Output "MISS $m  <-- 必须补" }
}
foreach ($m in @('elink.exe', 'link.ini')) {
    $p = Join-Path $root $m
    if (Test-Path -LiteralPath $p) { Write-Output "OK   $m（静态编译可用）" }
    else { Write-Output "WARN 缺 $m（只能是动态编译，正版环境应包含）" }
}
$libCount = (Get-ChildItem -LiteralPath (Join-Path $root 'lib') -File -ErrorAction SilentlyContinue).Count
Write-Output "lib 下文件数: $libCount（你工程用到 ExuiKrnln / 精易 / 鱼刺 / protobuf，检查是否都在）"

if (Test-Path -LiteralPath $OutZip) { Remove-Item -LiteralPath $OutZip -Force }
Compress-Archive -Path $root -DestinationPath $OutZip -CompressionLevel Optimal
Remove-Item -LiteralPath $stage -Recurse -Force

$sz = [math]::Round((Get-Item -LiteralPath $OutZip).Length / 1MB, 1)
Write-Output "`n已生成: $OutZip  ($sz MB)"
Write-Output "下一步: gh release create epl-env --repo <org>/<repo> `"$OutZip`""
