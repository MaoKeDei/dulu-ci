<#
.SYNOPSIS
    在 GitHub Actions (windows-latest) 上驱动易语言 IDE 完成一次编译。

.DESCRIPTION
    易语言没有命令行编译器，只能"起 IDE → 打开工程 → 发快捷键 → 处理弹窗"。
    本脚本做四件事：
      1. 起 e.exe 并等主窗口就绪
      2. 把窗口置前，发编译快捷键（默认 F7）
      3. 等产物 exe 出现（期间吞掉可能的模态弹窗）
      4. 超时则截图留证并失败退出

    快捷键/弹窗行为因易语言版本而异，可用参数覆盖，见 -CompileKey / -DialogDismissKey。

.NOTES
    仅用于正版或官方免费版环境包。不要放入来源不明的二进制。
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$EplRoot,
    [Parameter(Mandatory = $true)][string]$ProjectPath,
    [Parameter(Mandatory = $true)][string]$OutDir,
    [string]$CompileKey = '{F7}',
    [string]$DialogDismissKey = '{ENTER}',
    [int]$StartTimeoutSec = 120,
    [int]$CompileTimeoutSec = 420
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Win32 {
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
}
"@

$exe = Join-Path $EplRoot 'e.exe'
if (-not (Test-Path -LiteralPath $exe)) { throw "找不到编译器: $exe" }
if (-not (Test-Path -LiteralPath $ProjectPath)) { throw "找不到工程: $ProjectPath" }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

Write-Output "编译器: $exe"
Write-Output "工程  : $ProjectPath"

# 记录编译前已有的 exe 时间戳，用"新出现的更晚的 exe"判定编译成功
$projDir = Split-Path -Parent $ProjectPath
$before = @{}
Get-ChildItem -LiteralPath $projDir -Filter *.exe -ErrorAction SilentlyContinue |
    ForEach-Object { $before[$_.FullName] = $_.LastWriteTimeUtc }

$proc = Start-Process -FilePath $exe -ArgumentList "`"$ProjectPath`"" -PassThru
Write-Output "PID: $($proc.Id)"

# 1) 等主窗口
$sw = [Diagnostics.Stopwatch]::StartNew()
$hWnd = [IntPtr]::Zero
while ($sw.Elapsed.TotalSeconds -lt $StartTimeoutSec) {
    Start-Sleep -Milliseconds 800
    $proc.Refresh()
    if ($proc.HasExited) { throw "e.exe 提前退出，退出码 $($proc.ExitCode)" }
    if ($proc.MainWindowHandle -ne [IntPtr]::Zero) {
        $hWnd = $proc.MainWindowHandle
        break
    }
}
if ($hWnd -eq [IntPtr]::Zero) { throw "等待 IDE 主窗口超时（${StartTimeoutSec}s）" }
Write-Output "主窗口: $hWnd —— $($proc.MainWindowTitle)"

# 2) 置前 + 发编译快捷键
Start-Sleep -Seconds 3                     # 等工程加载完
[Win32]::ShowWindow($hWnd, 9) | Out-Null   # SW_RESTORE
[Win32]::SetForegroundWindow($hWnd) | Out-Null
Start-Sleep -Milliseconds 600
Write-Output "发送编译快捷键 $CompileKey"
[System.Windows.Forms.SendKeys]::SendWait($CompileKey)

# 3) 等产物
$sw.Restart()
$produced = $null
while ($sw.Elapsed.TotalSeconds -lt $CompileTimeoutSec) {
    Start-Sleep -Seconds 2
    # 易语言编译后可能有提示框（"编译成功"/"是否覆盖"），盲发回车放行
    if (-not $proc.HasExited) {
        [Win32]::SetForegroundWindow($hWnd) | Out-Null
        [System.Windows.Forms.SendKeys]::SendWait($DialogDismissKey)
    }
    $now = Get-ChildItem -LiteralPath $projDir -Filter *.exe -ErrorAction SilentlyContinue |
        Where-Object {
            -not $before.ContainsKey($_.FullName) -or $_.LastWriteTimeUtc -gt $before[$_.FullName]
        }
    if ($now) { $produced = $now; break }
    if ($proc.HasExited) { break }
}

if (-not $produced) {
    # 失败留证：截图 + 列出进程窗口标题
    $shot = Join-Path $OutDir 'compile-failed.png'
    try {
        Add-Type -AssemblyName System.Drawing
        $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
        $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
        $bmp.Save($shot, [System.Drawing.Imaging.ImageFormat]::Png)
        $g.Dispose(); $bmp.Dispose()
        Write-Output "失败截图: $shot"
    } catch { Write-Output "截图失败: $_" }
    Get-Process | Where-Object { $_.MainWindowTitle } |
        Select-Object Id, ProcessName, MainWindowTitle | Format-Table -AutoSize | Out-String | Write-Output
    throw "编译超时（${CompileTimeoutSec}s），未发现新产物"
}

foreach ($f in $produced) {
    $dest = Join-Path $OutDir $f.Name
    Copy-Item -LiteralPath $f.FullName -Destination $dest -Force
    Write-Output "产物: $dest ($($f.Length) bytes)"
}

if (-not $proc.HasExited) { $proc.CloseMainWindow() | Out-Null; Start-Sleep -Seconds 2 }
if (-not $proc.HasExited) { $proc.Kill() }
Write-Output 'DONE'
