# ============================================
#  Mouse cursor uninstaller (restores backup)
# ============================================
$ErrorActionPreference = 'Stop'

$setName = Split-Path -Leaf $PSScriptRoot
$backup = Join-Path $env:LOCALAPPDATA 'CursorPackBackup\cursors.reg'
$key = 'HKCU:\Control Panel\Cursors'

Write-Host ("正在卸载指针方案: " + $setName) -ForegroundColor Cyan

# 1. Remove our scheme entry
$schemesKey = $key + '\Schemes'
if (Test-Path $schemesKey) {
    try { Remove-ItemProperty -Path $schemesKey -Name $setName -ErrorAction Stop } catch {}
}

# 2. Restore pre-install backup
if (Test-Path $backup) {
    & reg.exe import $backup | Out-Null
    Write-Host "已恢复安装前的指针设置。"
} else {
    Write-Host "未找到备份文件,跳过恢复(请在 控制面板-鼠标-指针 中手动选择方案)。"
}

# 3. Delete copied cursor files
$dstDir = Join-Path $env:LOCALAPPDATA ("Cursors\" + $setName)
if (Test-Path $dstDir) {
    Remove-Item -Path $dstDir -Recurse -Force
    Write-Host ("已删除 " + $dstDir)
}

# 4. Refresh
Add-Type @'
using System;
using System.Runtime.InteropServices;
public class CurRefresh2 {
    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SystemParametersInfo(int uAction, int uParam, IntPtr lpvParam, int fuWinIni);
    public static void Do() { SystemParametersInfo(0x0057, 0, IntPtr.Zero, 0x01 | 0x02); }
}
'@
[CurRefresh2]::Do() | Out-Null
Write-Host "卸载完成。" -ForegroundColor Green

