# 一次出全套界面图（Windows GDI+ / 真实系统字体 / 2x）
# 数据与控件树取自 dulu.e 的结构快照；皮肤位图为近似，非 EXUI 原稿
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$S = 2
$outDir = Join-Path $PSScriptRoot 'out'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

function P([double]$v) { [int][math]::Round($v * $S) }
function C([int]$r, [int]$g, [int]$b) { [System.Drawing.Color]::FromArgb(255, $r, $g, $b) }

$WHITE = C 255 255 255
$TEXT = C 0x21 0x25 0x29
$TEXT2 = C 0x5C 0x5F 0x66
$TEXT3 = C 0x8A 0x8F 0x98
$LINE = C 0xE6 0xE2 0xDE
$LINE2 = C 0xF1 0xEE 0xEB
$PRIM = C 0x16 0x3F 0xFF
$GREEN = C 0x2B 0x8A 0x3E
$BORDER = C 0xDE 0xE2 0xE6
$BOXBD = C 0xD6 0xDB 0xDF

$LOG_RED = C 0xFF 0x6B 0x6B
$LOG_ORANGE = C 0xFD 0x7E 0x14
$LOG_LIME = C 0x5C 0x94 0x0D
$LOG_CYAN = C 0x0B 0x72 0x85
$LOG_INDIGO = C 0x36 0x4F 0xC7
$LOG_IND4 = C 0x74 0x8F 0xFC

$fontName = 'Microsoft YaHei'
$installed = (New-Object System.Drawing.Text.InstalledFontCollection).Families | ForEach-Object { $_.Name }
if ($installed -notcontains $fontName) { Write-Output "WARN: 缺 $fontName，回退 Arial"; $fontName = 'Arial' }
else { Write-Output "OK: 真实字体 $fontName" }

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

function Path-RR {
    param($X, $Y, $W, $H, $R)
    $qx = P $X; $qy = P $Y; $qw = P $W; $qh = P $H; $qr = P $R
    if ($qr * 2 -gt $qw) { $qr = [int]($qw / 2) }
    if ($qr * 2 -gt $qh) { $qr = [int]($qh / 2) }
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    if ($qr -le 0) { $p.AddRectangle((New-Object System.Drawing.Rectangle($qx, $qy, $qw, $qh))); return $p }
    $d = $qr * 2
    $p.AddArc($qx, $qy, $d, $d, 180, 90)
    $p.AddArc($qx + $qw - $d, $qy, $d, $d, 270, 90)
    $p.AddArc($qx + $qw - $d, $qy + $qh - $d, $d, $d, 0, 90)
    $p.AddArc($qx, $qy + $qh - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    $p
}

function Fill-RR {
    param($gr, $X, $Y, $W, $H, $R, $Fill, $Stroke, $StrokeW = 1)
    $p = Path-RR $X $Y $W $H $R
    if ($Fill) { $b = New-Object System.Drawing.SolidBrush($Fill); $gr.FillPath($b, $p); $b.Dispose() }
    if ($Stroke) { $pen = New-Object System.Drawing.Pen($Stroke, [single](P $StrokeW)); $pen.Alignment = 'Inset'; $gr.DrawPath($pen, $p); $pen.Dispose() }
    $p.Dispose()
}

function New-G {
    param($W, $H)
    $bmp = New-Object System.Drawing.Bitmap (P $W), (P $H)
    $bmp.SetResolution(96 * $S, 96 * $S)
    $gr = [System.Drawing.Graphics]::FromImage($bmp)
    $gr.SmoothingMode = 'AntiAlias'
    $gr.TextRenderingHint = 'AntiAliasGridFit'
    $gr.Clear($WHITE)
    @{ bmp = $bmp; g = $gr }
}

function Save-Img { param($o, $Name) $p = Join-Path $outDir $Name; $o.bmp.Save($p, [System.Drawing.Imaging.ImageFormat]::Png); $o.g.Dispose(); $o.bmp.Dispose(); Write-Output $p }

function Draw-Logo { param($gr, $X, $Y, $Sz) Fill-RR $gr $X $Y $Sz $Sz ($Sz * 0.24) (C 0x12 0x9C 0xE8) $null; T $gr 'D' $X $Y ($Sz * 0.62) $WHITE -Bold -Align 'c' -BoxW $Sz -BoxH $Sz }

function New-Frame {
    param([string]$Active)
    $o = New-G 1090 680
    $gr = $o.g
    $pen = New-Object System.Drawing.Pen($LINE, [single](P 1))
    $gr.DrawLine($pen, 0, (P 44.5), (P 1082), (P 44.5)); $pen.Dispose()
    Draw-Logo $gr 8 8 24
    foreach ($n in @(@('账号列表', 79), @('运行日志', 144), @('插件中心', 209), @('其他设置', 274))) {
        $sel = ($n[0] -eq $Active)
        $col = if ($sel) { $PRIM } else { $TEXT }
        T $gr $n[0] ($n[1] - 2) 15 12 $col -Bold:$sel -BoxW 64 -BoxH 30
        if ($sel) { $sb = New-Object System.Drawing.SolidBrush($PRIM); $gr.FillRectangle($sb, (P ($n[1] + 5)), (P 42), (P 50), (P 4)); $sb.Dispose() }
    }
    $pen = New-Object System.Drawing.Pen($TEXT2, [single](P 1.2))
    $gr.DrawLine($pen, (P 1025.6), (P 30), (P 1034.4), (P 30))
    $gr.DrawLine($pen, (P 1056), (P 26), (P 1064), (P 34))
    $gr.DrawLine($pen, (P 1064), (P 26), (P 1056), (P 34)); $pen.Dispose()
    $o
}

function Draw-List {
    param($gr, $X, $Y, $W, $Cols, $Rows, $RowColor, $CellColor)
    $cx = $X
    foreach ($c in $Cols) {
        $al = if ($c[2] -eq 'r') { 'r' } else { 'l' }
        T $gr $c[0] ($cx + 6) $Y 12 $TEXT -Align $al -BoxW ($c[1] - 12) -BoxH 24
        $cx += $c[1]
    }
    $pen = New-Object System.Drawing.Pen($LINE, [single](P 1))
    $gr.DrawLine($pen, (P $X), (P ($Y + 24.5)), (P ($X + $W)), (P ($Y + 24.5))); $pen.Dispose()
    $ry = $Y + 24
    for ($i = 0; $i -lt $Rows.Count; $i++) {
        $cx = $X
        for ($j = 0; $j -lt $Cols.Count; $j++) {
            $c = $Cols[$j]
            $col = $TEXT
            if ($RowColor -and $RowColor.ContainsKey($i)) { $col = $RowColor[$i] }
            if ($CellColor -and $CellColor.ContainsKey($i)) { $cc = $CellColor[$i]; if ($cc.ContainsKey($j)) { $col = $cc[$j] } }
            $al = if ($c[2] -eq 'r') { 'r' } else { 'l' }
            $txt = [string]$Rows[$i][$j]
            T $gr $txt ($cx + 6) $ry 12 $col -Align $al -BoxW ($c[1] - 12) -BoxH 26
            $cx += $c[1]
        }
        $pen = New-Object System.Drawing.Pen($LINE2, [single](P 1))
        $gr.DrawLine($pen, (P ($X + 4)), (P ($ry + 26.5)), (P ($X + $W - 4)), (P ($ry + 26.5))); $pen.Dispose()
        $ry += 26
    }
}

function Draw-Check {
    param($gr, $X, $Y, $W, $H, $Label, [bool]$Checked)
    $bs = 16; $bx = $X + 4; $by = $Y + ($H - $bs) / 2
    if ($Checked) {
        Fill-RR $gr $bx $by $bs $bs 3 $WHITE $PRIM 1.4
        $pen = New-Object System.Drawing.Pen($PRIM, [single](P 1.7))
        $pen.StartCap = 'Round'; $pen.EndCap = 'Round'; $pen.LineJoin = 'Round'
        $pts = [System.Drawing.PointF[]]@(
            (New-Object System.Drawing.PointF((P ($bx + 4.0)), (P ($by + 8.2)))),
            (New-Object System.Drawing.PointF((P ($bx + 6.9)), (P ($by + 11.2)))),
            (New-Object System.Drawing.PointF((P ($bx + 12.3)), (P ($by + 4.6))))
        )
        $gr.DrawLines($pen, $pts); $pen.Dispose()
    }
    else { Fill-RR $gr $bx $by $bs $bs 3 $WHITE $BOXBD 1.1 }
    T $gr $Label ($bx + 23) $Y 12 $TEXT -BoxW ($W - 27) -BoxH $H
}

function Draw-Btn {
    param($gr, $X, $Y, $W, $H, $Label, [string]$Kind = 'normal')
    if ($Kind -eq 'primary') { Fill-RR $gr $X $Y $W $H 3 $PRIM $null; T $gr $Label $X ($Y + 1) 12 $WHITE -Bold -Align 'c' -BoxW $W -BoxH ($H - 2) }
    else { Fill-RR $gr $X $Y $W $H 3 $WHITE $BORDER 1; T $gr $Label $X ($Y + 1) 12 $TEXT -Align 'c' -BoxW $W -BoxH ($H - 2) }
}

# ---------- 01 账号列表 ----------
$o = New-Frame '账号列表'; $gr = $o.g
$cols = @(@('ID', 60, 'l'), @('账号', 90, 'l'), @('昵称', 100, 'l'), @('等级', 80, 'r'), @('接收', 80, 'r'),
    @('发送', 80, 'r'), @('设备', 70, 'l'), @('版本', 60, 'l'), @('状态', 60, 'l'), @('在线时长', 110, 'l'), @('附加信息', 260, 'l'))
$rows = @(
    @('1', '3036688716', '晚风不打烊', '64', '1,284', '973', 'Android', '9.2.20', '在线', '3天12小时', '扫码登录 · 群 12'),
    @('2', '2551214873', '咕咕咕', '58', '642', '410', 'Android', '9.2.20', '在线', '1天04小时', '缓存登录 · 群 6'),
    @('3', '3886426358', '清和', '31', '88', '52', 'Android', '9.2.20', '离线', '—', '设备锁验证中'),
    @('4', '2047617726', '拾光', '72', '3,915', '2,044', 'Android', '9.2.20', '在线', '11天08小时', '等级加速中'))
$cell = @{}
for ($i = 0; $i -lt $rows.Count; $i++) {
    $sc = if ($rows[$i][8] -eq '在线') { $GREEN } else { $TEXT3 }
    $cell[$i] = @{ 8 = $sc }
}
Draw-List $gr 20 55 1050 $cols $rows $null $cell
Save-Img $o '01_账号列表.png'

# ---------- 02 运行日志 ----------
$o = New-Frame '运行日志'; $gr = $o.g
$cols = @(@('ID', 60, 'l'), @('时间', 150, 'l'), @('类型', 80, 'l'), @('来源', 100, 'l'), @('内容', 660, 'l'))
$rows = @(
    @('1', '18:20:31', '原始数据', '3036688716', '包序: 205, 命令: trpc.msg.olpush.OlPushService.MsgPush 内容: 0a2e0a22...'),
    @('2', '18:20:31', '节点', '3036688716', '连接节点成功, 时延 38ms'),
    @('3', '18:20:32', '签名', '3036688716', '{"code":0,"data":{"sign":"0a2e...","token":"H4sIA..."}}'),
    @('4', '18:20:32', '群聊消息', '晚风不打烊', '[群 98412****] 清和: 今天几点开服'),
    @('5', '18:20:33', '插件', '点歌插件', '[发送消息_群聊] 发送成功, [CQ:record,file=...]'),
    @('6', '18:20:33', '好友消息', '咕咕咕', '私聊 · [CQ:image] 收到图片消息'))
$rc = @{ 0 = $LOG_RED; 1 = $LOG_CYAN; 2 = $LOG_LIME; 3 = $LOG_INDIGO; 4 = $LOG_ORANGE; 5 = $LOG_IND4 }
Draw-List $gr 20 55 1050 $cols $rows $rc $null
Save-Img $o '02_运行日志.png'

# ---------- 03 插件中心 ----------
$o = New-Frame '插件中心'; $gr = $o.g
$cols = @(@('名称', 220, 'l'), @('作者', 160, 'l'), @('版本', 110, 'l'), @('最新', 110, 'l'), @('权重', 60, 'r'))
$rows = @(
    @('点歌插件', '喵科大', '1.4.2', '1.4.2', '3'),
    @('签到系统', '喵科大', '2.0.0', '2.1.0', '2'),
    @('群管助手', 'MaoKeDei', '0.9.7', '0.9.7', '4'),
    @('LLM 对话', 'MaoKeDei', '1.1.0', '1.2.3', '1'))
Draw-List $gr 20 55 700 $cols $rows $null $null
Fill-RR $gr 20 610 700 50 2 $WHITE $LINE 1
Draw-Btn $gr 30 619 100 32 '添加插件'
Draw-Btn $gr 135 619 100 32 '插件市场'
Fill-RR $gr 730 55 340 605 2 $WHITE $LINE 1
T $gr '插件详情' 750 73 14 $TEXT -Bold -BoxW 300 -BoxH 24
$pen = New-Object System.Drawing.Pen($LINE, [single](P 1))
$gr.DrawLine($pen, (P 750), (P 103.5), (P 1050), (P 103.5)); $pen.Dispose()
$yy = 116
foreach ($ln in @('点歌插件  v1.4.2', '', '作者：喵科大', '权重：3', '', '说明：', '支持网易云 / QQ音乐点歌，', '按关键词触发，已适配当前', '协议端消息格式。')) {
    $c = if ($yy -lt 236) { $TEXT } else { $TEXT2 }
    T $gr $ln 750 $yy 12 $c -BoxW 300 -BoxH 24
    $yy += 24
}
Save-Img $o '03_插件中心.png'

# ---------- 04 其他设置 ----------
$o = New-Frame '其他设置'; $gr = $o.g
T $gr '框架相关' 20 63 14 $TEXT -Bold -BoxW 200 -BoxH 24
Draw-Check $gr 20 95 90 32 '自动登录' $true
Draw-Check $gr 120 95 90 32 '被挤重登' $false
Draw-Check $gr 220 95 90 32 '静默启动' $false
Draw-Check $gr 320 95 90 32 '等级加速' $false
T $gr '日志设置' 20 133 14 $TEXT -Bold -BoxW 200 -BoxH 24
$labels = @('输出日志', '日志置底', '原始数据', '插件消息', '群聊事件', '好友事件', '群聊消息', '好友消息', '临时消息')
$checked = @($true, $true, $false, $true, $true, $true, $true, $true, $true)
for ($i = 0; $i -lt $labels.Count; $i++) { Draw-Check $gr (20 + $i * 100) 165 90 32 $labels[$i] $checked[$i] }
T $gr '框架版本' 20 203 12 $TEXT2 -BoxW 160 -BoxH 20
T $gr 'v1.8.18  ·  最新版' 20 228 12 $TEXT -BoxW 240 -BoxH 24
Draw-Btn $gr 970 575 80 32 '保存设置' 'primary'
Draw-Btn $gr 880 575 80 32 '下载最新'
Save-Img $o '04_其他设置.png'

# ---------- 05 悬浮窗 ----------
$o = New-G 188 68; $gr = $o.g
Fill-RR $gr 0.5 0.5 187 67 6 $WHITE $LINE 1
Fill-RR $gr 12 12 44 44 22 (C 0xE7 0xF2 0xFE) $null
Draw-Logo $gr 19 19 30
T $gr '3036688716' 58 8 11 $TEXT -Bold -BoxW 120 -BoxH 20
T $gr '在线 · 12 群' 58 30 10 $GREEN -BoxW 120 -BoxH 20
Save-Img $o '05_悬浮窗.png'

# ---------- 06 信息框 ----------
$o = New-G 520 160; $gr = $o.g
Fill-RR $gr 0.5 0.5 519 159 6 $WHITE $LINE 1
T $gr '提示' 20 16 14 $TEXT -Bold -BoxW 200 -BoxH 24
$pen = New-Object System.Drawing.Pen($TEXT2, [single](P 1.2))
$gr.DrawLine($pen, (P 486), (P 26), (P 494), (P 34))
$gr.DrawLine($pen, (P 494), (P 26), (P 486), (P 34)); $pen.Dispose()
T $gr '插件【点歌插件】加载失败：未找到初始化指针 Init_DuLu' 20 56 12 $TEXT -BoxW 480 -BoxH 24
Draw-Btn $gr 435 105 60 32 '确定' 'primary'
Draw-Btn $gr 365 105 60 32 '取消'
Save-Img $o '06_信息框.png'

Write-Output 'ALL DONE'
