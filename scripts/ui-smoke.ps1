# UI 冒烟渲染：在 windows-latest 上用 GDI+ 真实字体出一张界面图
# 目的不是还原 EXUI，而是验证 CI 具备"改 UI -> 自动出图"的能力
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$S = 2
$outDir = Join-Path $PSScriptRoot 'out'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

function P([double]$v) { [int][math]::Round($v * $S) }
function C([int]$r, [int]$g, [int]$b) { [System.Drawing.Color]::FromArgb(255, $r, $g, $b) }

$TEXT = C 0x21 0x25 0x29
$TEXT2 = C 0x5C 0x5F 0x66
$TEXT3 = C 0x8A 0x8F 0x98
$LINE = C 0xE6 0xE2 0xDE
$LINE2 = C 0xF1 0xEE 0xEB
$PRIM = C 0x16 0x3F 0xFF
$GREEN = C 0x2B 0x8A 0x3E

$fontName = 'Microsoft YaHei'
$installed = (New-Object System.Drawing.Text.InstalledFontCollection).Families | ForEach-Object { $_.Name }
if ($installed -notcontains $fontName) {
    Write-Output "WARN: 未安装 $fontName，回退 Arial"
    $fontName = 'Arial'
}
else { Write-Output "OK: 使用真实字体 $fontName" }

$fontCache = @{}
function F([double]$sizePx, [switch]$Bold) {
    $k = "$sizePx-$($Bold.IsPresent)"
    if (-not $fontCache.ContainsKey($k)) {
        $st = if ($Bold) { [System.Drawing.FontStyle]::Bold } else { [System.Drawing.FontStyle]::Regular }
        $fontCache[$k] = New-Object System.Drawing.Font($fontName, [single](P $sizePx), $st, [System.Drawing.GraphicsUnit]::Pixel)
    }
    $fontCache[$k]
}

function T {
    param($gr, [string]$Text, $X, $Y, $Size, $Color, [switch]$Bold, [string]$Align = 'l', $BoxW = 100, $BoxH = 24)
    $f = F $Size -Bold:$Bold
    $sf = New-Object System.Drawing.StringFormat
    $sf.LineAlignment = 'Center'
    $sf.Alignment = if ($Align -eq 'c') { 'Center' } elseif ($Align -eq 'r') { 'Far' } else { 'Near' }
    $sf.FormatFlags = 'NoWrap'
    $rect = New-Object System.Drawing.RectangleF((P $X), (P $Y), [single](P $BoxW), [single](P $BoxH))
    $br = New-Object System.Drawing.SolidBrush($Color)
    $gr.DrawString($Text, $f, $br, $rect, $sf)
    $br.Dispose(); $sf.Dispose()
}

$W = 1090; $H = 680
$bmp = New-Object System.Drawing.Bitmap (P $W), (P $H)
$bmp.SetResolution(96 * $S, 96 * $S)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
$g.TextRenderingHint = 'AntiAliasGridFit'
$g.Clear([System.Drawing.Color]::White)

# 顶栏
$pen = New-Object System.Drawing.Pen($LINE, [single](P 1))
$g.DrawLine($pen, 0, (P 44.5), (P 1082), (P 44.5)); $pen.Dispose()
$b = New-Object System.Drawing.SolidBrush((C 0x12 0x9C 0xE8))
$g.FillEllipse($b, (P 8), (P 8), (P 24), (P 24)); $b.Dispose()
$navs = @(@('账号列表', 79), @('运行日志', 144), @('插件中心', 209), @('其他设置', 274))
foreach ($n in $navs) {
    $sel = ($n[0] -eq '账号列表')
    $col = if ($sel) { $PRIM } else { $TEXT }
    T $g $n[0] ($n[1] - 2) 15 12 $col -Bold:$sel -BoxW 64 -BoxH 30
    if ($sel) {
        $sb = New-Object System.Drawing.SolidBrush($PRIM)
        $g.FillRectangle($sb, (P ($n[1] + 5)), (P 42), (P 50), (P 4)); $sb.Dispose()
    }
}

# 表头
$cols = @(@('ID', 60, 'l'), @('账号', 90, 'l'), @('昵称', 100, 'l'), @('等级', 80, 'r'), @('接收', 80, 'r'),
    @('发送', 80, 'r'), @('设备', 70, 'l'), @('版本', 60, 'l'), @('状态', 60, 'l'),
    @('在线时长', 110, 'l'), @('附加信息', 260, 'l'))
$cx = 20
foreach ($c in $cols) {
    $al = if ($c[2] -eq 'r') { 'r' } else { 'l' }
    T $g $c[0] ($cx + 6) 55 12 $TEXT -Align $al -BoxW ($c[1] - 12) -BoxH 24
    $cx += $c[1]
}
$pen = New-Object System.Drawing.Pen($LINE, [single](P 1))
$g.DrawLine($pen, (P 20), (P 79.5), (P 1070), (P 79.5)); $pen.Dispose()

# 数据行
$rows = @(
    @('1', '3036688716', '晚风不打烊', '64', '1,284', '973', 'Android', '9.2.20', '在线', '3天12小时', '扫码登录 · 群 12'),
    @('2', '2551214873', '咕咕咕', '58', '642', '410', 'Android', '9.2.20', '在线', '1天04小时', '缓存登录 · 群 6'),
    @('3', '3886426358', '清和', '31', '88', '52', 'Android', '9.2.20', '离线', '—', '设备锁验证中'),
    @('4', '2047617726', '拾光', '72', '3,915', '2,044', 'Android', '9.2.20', '在线', '11天08小时', '等级加速中')
)
$ry = 79
for ($i = 0; $i -lt $rows.Count; $i++) {
    $cx = 20
    for ($j = 0; $j -lt $cols.Count; $j++) {
        $c = $cols[$j]
        $col = $TEXT
        if ($j -eq 8) { $col = if ($rows[$i][8] -eq '在线') { $GREEN } else { $TEXT3 } }
        $al = if ($c[2] -eq 'r') { 'r' } else { 'l' }
        $txt = [string]$rows[$i][$j]
        T $g $txt ($cx + 6) $ry 12 $col -Align $al -BoxW ($c[1] - 12) -BoxH 26
        $cx += $c[1]
    }
    $pen = New-Object System.Drawing.Pen($LINE2, [single](P 1))
    $g.DrawLine($pen, (P 24), (P ($ry + 26.5)), (P 1066), (P ($ry + 26.5))); $pen.Dispose()
    $ry += 26
}

T $g "CI render · $fontName · ${S}x" 20 640 11 $TEXT3 -BoxW 400 -BoxH 20

$file = Join-Path $outDir '01_账号列表.png'
$bmp.Save($file, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
Write-Output "已生成: $file"
