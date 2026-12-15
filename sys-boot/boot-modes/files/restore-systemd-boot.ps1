<#
.SYNOPSIS
  Put systemd-boot back in front after a Windows or firmware update (run in Windows, as Administrator).
.DESCRIPTION
  Windows updates and some firmware updates replace the fallback loader \EFI\BOOT\BOOTX64.EFI with the Windows boot
  manager and/or move "Windows Boot Manager" to the first place in the firmware boot order.
  This script mounts the EFI system partition, restores the fallback loader from \EFI\systemd\systemd-bootx64.efi,
  makes sure a firmware entry for systemd-boot exists (bcdedit /copy {bootmgr}, path changed), and puts it first.
  Language independent (it matches GUIDs and the loader path, not the localized bcdedit labels).
  Run with -WhatIf to see what it would do. Copy: C:\ ... or from the ESP itself (S:\restore-systemd-boot.ps1).
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$Label = "Linux Boot Manager",
    [string]$Loader = "\EFI\systemd\systemd-bootx64.efi"
)
$ErrorActionPreference = "Stop"
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw "Run this in an elevated PowerShell (Run as administrator)."
}

# 1. mount the ESP on a free drive letter
$used = (Get-PSDrive -PSProvider FileSystem).Name
$letter = ('S','T','U','V','W' | Where-Object { $_ -notin $used } | Select-Object -First 1)
if (-not $letter) { throw "No free drive letter for the ESP." }
$esp = "${letter}:"
if ($PSCmdlet.ShouldProcess($esp, "mountvol /S")) { & mountvol $esp /S; if ($LASTEXITCODE) { throw "mountvol failed" } }
try {
    $src = Join-Path $esp $Loader
    $fallback = Join-Path $esp "EFI\BOOT\BOOTX64.EFI"
    if (-not (Test-Path $src)) { throw "$src not found: systemd-boot is not installed on this ESP (run bootctl install from Linux)." }

    # 2. fallback loader = systemd-boot
    $same = (Test-Path $fallback) -and ((Get-FileHash $src).Hash -eq (Get-FileHash $fallback).Hash)
    if ($same) { Write-Host "Fallback loader already systemd-boot." }
    elseif ($PSCmdlet.ShouldProcess($fallback, "replace with systemd-boot")) {
        if (Test-Path $fallback) { Copy-Item $fallback "$fallback.windows-bak" -Force }
        Copy-Item $src $fallback -Force
        Write-Host "Fallback loader restored (old one kept as BOOTX64.EFI.windows-bak)."
    }

    # 3. firmware entry for systemd-boot: reuse an existing one, otherwise copy {bootmgr} and change its path
    $blocks = ((& bcdedit /enum firmware) -join "`n") -split "(?:\r?\n){2,}"
    $guid = $null
    foreach ($b in $blocks) {
        if ($b -match [regex]::Escape("systemd-bootx64.efi") -and $b -match "\{[0-9a-fA-F\-]{36}\}") { $guid = $Matches[0]; break }
    }
    if ($guid) { Write-Host "Firmware entry exists: $guid" }
    elseif ($PSCmdlet.ShouldProcess($Label, "create firmware entry")) {
        $out = (& bcdedit /copy "{bootmgr}" /d $Label) -join " "
        if ($out -notmatch "\{[0-9a-fA-F\-]{36}\}") { throw "bcdedit /copy gave no GUID: $out" }
        $guid = $Matches[0]
        & bcdedit /set $guid path $Loader | Out-Null
        Write-Host "Created firmware entry $guid"
    }

    # 4. first in the firmware boot order
    if ($guid -and $PSCmdlet.ShouldProcess($guid, "bcdedit /set {fwbootmgr} displayorder ... /addfirst")) {
        & bcdedit /set "{fwbootmgr}" displayorder $guid /addfirst | Out-Null
        Write-Host "Boot order:"; & bcdedit /enum "{fwbootmgr}"
    }
}
finally {
    if (Test-Path $esp) { & mountvol $esp /D }
}
