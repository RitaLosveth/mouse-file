# ============================================
#  Mouse cursor installer (auto-detects folder name)
# ============================================
$ErrorActionPreference = 'Stop'

$setName = Split-Path -Leaf $PSScriptRoot
$srcDir = $PSScriptRoot
$dstDir = Join-Path $env:LOCALAPPDATA ("Cursors\" + $setName)
$backup = Join-Path $env:LOCALAPPDATA 'CursorPackBackup\cursors.reg'

Write-Host ("正在安装指针方案: " + $setName) -ForegroundColor Cyan

# 1. Backup current cursor registry settings (first time only)
if (-not (Test-Path $backup)) {
    New-Item -ItemType Directory -Force -Path (Split-Path $backup) | Out-Null
    & reg.exe export "HKCU\Control Panel\Cursors" $backup /y | Out-Null
    if (Test-Path $backup) { Write-Host ("已备份当前指针设置 -> " + $backup) }
}

# 2. Copy .cur files into Windows cursors folder
New-Item -ItemType Directory -Force -Path $dstDir | Out-Null
Copy-Item -Path (Join-Path $srcDir '*.cur') -Destination $dstDir -Force

# 3. Apply registry slots
$map = [ordered]@{
    Arrow       = '01_arrow.cur'
    Help        = '02_help.cur'
    AppStarting = '03_appstart.cur'
    Wait        = '04_wait.cur'
    Hand        = '05_hand.cur'
    Crosshair   = '06_cross.cur'
    SizeAll     = '07_move.cur'
    SizeNS      = '08_sizens.cur'
    SizeWE      = '09_sizewh.cur'
    SizeNWSE    = '10_sizenwse.cur'
    SizeNESW    = '11_sizenesw.cur'
    No          = '12_no.cur'
    IBeam       = '13_ibeam.cur'
    NWPen       = '14_pen.cur'
    UpArrow     = '16_split_v.cur'
    Pin         = '19_pin.cur'
}
$key = 'HKCU:\Control Panel\Cursors'
foreach ($name in $map.Keys) {
    Set-ItemProperty -Path $key -Name $name -Value (Join-Path $dstDir $map[$name]) -Type ExpandString
}

# 4. Register scheme (Windows fixed order, 17 entries)
#    Arrow,Help,AppStarting,Wait,Crosshair,IBeam,NWPen,No,SizeNS,SizeWE,SizeNWSE,SizeNESW,SizeAll,UpArrow,Hand,Pin,Person
$schemeFiles = @(
    '01_arrow.cur','02_help.cur','03_appstart.cur','04_wait.cur',
    '06_cross.cur','13_ibeam.cur','14_pen.cur','12_no.cur',
    '08_sizens.cur','09_sizewh.cur','10_sizenwse.cur','11_sizenesw.cur',
    '07_move.cur','16_split_v.cur','05_hand.cur','19_pin.cur',''
)
$schemeValue = ($schemeFiles | ForEach-Object { if ($_ -eq '') { '' } else { Join-Path $dstDir $_ } }) -join ','
$schemesKey = $key + '\Schemes'
if (-not (Test-Path $schemesKey)) { New-Item -Path $schemesKey -Force | Out-Null }
Set-ItemProperty -Path $schemesKey -Name $setName -Value $schemeValue
& reg.exe add "HKCU\Control Panel\Cursors" /ve /d $setName /f | Out-Null

# 5. Refresh cursors immediately
Add-Type @'
using System;
using System.Runtime.InteropServices;
public class CurRefresh {
    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SystemParametersInfo(int uAction, int uParam, IntPtr lpvParam, int fuWinIni);
    public static void Do() { SystemParametersInfo(0x0057, 0, IntPtr.Zero, 0x01 | 0x02); }
}
'@
[CurRefresh]::Do() | Out-Null

Write-Host ("完成! 指针方案 [" + $setName + "] 已应用。") -ForegroundColor Green
Write-Host "附加指针(未自动分配,可在 控制面板-鼠标-指针 中手动选择):"
Write-Host "  15_pen_no  = 不可用于手写"
Write-Host "  17_split_h = 水平调整(分割)"
Write-Host "  18_split_d = 对角线调整(分割)"
Write-Host "  20_unavail = 临时不可用"

