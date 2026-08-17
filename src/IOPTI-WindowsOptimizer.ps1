<#
.SYNOPSIS
  IOPTI - Optimizador integral para Windows 10/11.
.DESCRIPTION
  Aplica optimizaciones de rendimiento, privacidad, red, gaming, almacenamiento,
  servicios y reparación del sistema. Soporta modo seguro, balanceado, agresivo,
  copias de seguridad del registro, punto de restauración y -WhatIf.
#>
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
param(
    [ValidateSet('Safe', 'Balanced', 'Aggressive')]
    [string]$Profile = 'Balanced',
    [switch]$CreateRestorePoint,
    [switch]$BackupRegistry,
    [switch]$RunRepair,
    [switch]$OptimizeDrives,
    [switch]$CleanTemp,
    [switch]$NetworkTweaks,
    [switch]$GamingTweaks,
    [switch]$PrivacyTweaks,
    [switch]$ServiceTweaks,
    [switch]$NonInteractive
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$Script:Report = [ordered]@{
    StartedAt = (Get-Date).ToString('o')
    Computer = $env:COMPUTERNAME
    User = $env:USERNAME
    Profile = $Profile
    Actions = New-Object System.Collections.Generic.List[object]
    Warnings = New-Object System.Collections.Generic.List[string]
}

function Add-ReportAction {
    param([string]$Area, [string]$Action, [string]$Status, [string]$Detail = '')
    $Script:Report.Actions.Add([ordered]@{
        Time = (Get-Date).ToString('o')
        Area = $Area
        Action = $Action
        Status = $Status
        Detail = $Detail
    }) | Out-Null
    $color = if ($Status -eq 'OK') { 'Green' } elseif ($Status -eq 'SKIP') { 'Yellow' } else { 'Red' }
    Write-Host "[$Status] $Area - $Action $Detail" -ForegroundColor $color
}

function Add-WarningMessage {
    param([string]$Message)
    $Script:Report.Warnings.Add($Message) | Out-Null
    Write-Warning $Message
}

function Test-IsAdministrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Invoke-SafeCommand {
    param(
        [string]$Area,
        [string]$Action,
        [scriptblock]$Command
    )
    try {
        if ($PSCmdlet.ShouldProcess($Action, $Area)) {
            & $Command
            Add-ReportAction -Area $Area -Action $Action -Status 'OK'
        } else {
            Add-ReportAction -Area $Area -Action $Action -Status 'SKIP' -Detail '(WhatIf)'
        }
    } catch {
        Add-ReportAction -Area $Area -Action $Action -Status 'ERROR' -Detail $_.Exception.Message
    }
}

function Set-RegistryValueSafe {
    param(
        [string]$Path,
        [string]$Name,
        [object]$Value,
        [Microsoft.Win32.RegistryValueKind]$Type = [Microsoft.Win32.RegistryValueKind]::DWord
    )
    Invoke-SafeCommand -Area 'Registro' -Action "$Path\$Name = $Value" -Command {
        if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
        New-ItemProperty -Path $Path -Name $Name -Value $Value -PropertyType $Type -Force | Out-Null
    }
}

function Backup-RegistryKeys {
    $backupDir = Join-Path $PSScriptRoot '..\backups'
    New-Item -Path $backupDir -ItemType Directory -Force | Out-Null
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $keys = @(
        'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects',
        'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management'
    )
    foreach ($key in $keys) {
        $file = Join-Path $backupDir (($key -replace '[\\:]', '_') + "-$stamp.reg")
        Invoke-SafeCommand -Area 'Backup' -Action "Exportar $key" -Command { reg.exe export $key $file /y | Out-Null }
    }
}

function Enable-RestorePoint {
    Invoke-SafeCommand -Area 'Seguridad' -Action 'Crear punto de restauración IOPTI' -Command {
        Checkpoint-Computer -Description 'IOPTI Windows Optimizer' -RestorePointType 'MODIFY_SETTINGS'
    }
}

function Optimize-Power {
    Invoke-SafeCommand -Area 'Energía' -Action 'Activar plan de alto rendimiento' -Command { powercfg.exe /setactive SCHEME_MIN | Out-Null }
    Invoke-SafeCommand -Area 'Energía' -Action 'Desactivar hibernación si el perfil no es Safe' -Command {
        if ($Profile -ne 'Safe') { powercfg.exe /hibernate off | Out-Null }
    }
    Invoke-SafeCommand -Area 'Energía' -Action 'Evitar suspensión en corriente alterna' -Command { powercfg.exe /change standby-timeout-ac 0 | Out-Null }
}

function Clear-SystemJunk {
    $paths = @($env:TEMP, "$env:WINDIR\Temp", "$env:LOCALAPPDATA\Microsoft\Windows\INetCache") | Where-Object { $_ -and (Test-Path $_) }
    foreach ($path in $paths) {
        Invoke-SafeCommand -Area 'Limpieza' -Action "Limpiar $path" -Command {
            Get-ChildItem -LiteralPath $path -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    Invoke-SafeCommand -Area 'Limpieza' -Action 'Vaciar papelera' -Command { Clear-RecycleBin -Force -ErrorAction SilentlyContinue }
    Invoke-SafeCommand -Area 'Limpieza' -Action 'Ejecutar cleanmgr sageset/sagerun' -Command {
        Start-Process -FilePath cleanmgr.exe -ArgumentList '/verylowdisk' -Wait -WindowStyle Hidden
    }
}

function Optimize-NetworkStack {
    Invoke-SafeCommand -Area 'Red' -Action 'Vaciar caché DNS' -Command { ipconfig.exe /flushdns | Out-Null }
    Invoke-SafeCommand -Area 'Red' -Action 'Restablecer Winsock' -Command { netsh.exe winsock reset | Out-Null }
    Invoke-SafeCommand -Area 'Red' -Action 'TCP autotuning normal' -Command { netsh.exe int tcp set global autotuninglevel=normal | Out-Null }
    Invoke-SafeCommand -Area 'Red' -Action 'ECN desactivado para compatibilidad' -Command { netsh.exe int tcp set global ecncapability=disabled | Out-Null }
}

function Set-PrivacyTweaks {
    Set-RegistryValueSafe -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection' -Name 'AllowTelemetry' -Value 1
    Set-RegistryValueSafe -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' -Name 'Enabled' -Value 0
    Set-RegistryValueSafe -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SubscribedContent-338389Enabled' -Value 0
    Set-RegistryValueSafe -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' -Name 'BingSearchEnabled' -Value 0
}

function Set-GamingTweaks {
    Set-RegistryValueSafe -Path 'HKCU:\Software\Microsoft\GameBar' -Name 'AllowAutoGameMode' -Value 1
    Set-RegistryValueSafe -Path 'HKCU:\Software\Microsoft\GameBar' -Name 'AutoGameModeEnabled' -Value 1
    Set-RegistryValueSafe -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'AppCaptureEnabled' -Value 0
    Set-RegistryValueSafe -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode' -Value 2
    Set-RegistryValueSafe -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'SystemResponsiveness' -Value 10
}

function Set-PerformanceTweaks {
    Set-RegistryValueSafe -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' -Name 'VisualFXSetting' -Value 2
    Set-RegistryValueSafe -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' -Name 'LargeSystemCache' -Value 0
    Set-RegistryValueSafe -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' -Name 'LongPathsEnabled' -Value 1
    if ($Profile -eq 'Aggressive') {
        Set-RegistryValueSafe -Path 'HKCU:\Control Panel\Desktop' -Name 'MenuShowDelay' -Value '80' -Type String
    }
}

function Set-ServiceOptimizations {
    $services = @('DiagTrack', 'dmwappushservice')
    if ($Profile -eq 'Aggressive') { $services += @('SysMain', 'WSearch', 'MapsBroker', 'RetailDemo') }
    foreach ($service in $services) {
        Invoke-SafeCommand -Area 'Servicios' -Action "Desactivar $service si existe" -Command {
            $svc = Get-Service -Name $service -ErrorAction SilentlyContinue
            if ($svc) {
                Stop-Service -Name $service -Force -ErrorAction SilentlyContinue
                Set-Service -Name $service -StartupType Disabled
            }
        }
    }
}

function Repair-WindowsImage {
    Invoke-SafeCommand -Area 'Reparación' -Action 'DISM RestoreHealth' -Command { DISM.exe /Online /Cleanup-Image /RestoreHealth | Out-Null }
    Invoke-SafeCommand -Area 'Reparación' -Action 'System File Checker' -Command { sfc.exe /scannow | Out-Null }
    Invoke-SafeCommand -Area 'Reparación' -Action 'CHKDSK online scan' -Command { chkdsk.exe $env:SystemDrive /scan | Out-Null }
}

function Optimize-StorageVolumes {
    $volumes = Get-Volume | Where-Object { $_.DriveLetter -and $_.DriveType -eq 'Fixed' }
    foreach ($volume in $volumes) {
        Invoke-SafeCommand -Area 'Almacenamiento' -Action "Optimizar unidad $($volume.DriveLetter):" -Command {
            Optimize-Volume -DriveLetter $volume.DriveLetter -Verbose
        }
    }
}

function Disable-StartupBloatwareTasks {
    $patterns = @('*Adobe*Update*', '*GoogleUpdateTask*', '*OneDrive*Standalone*')
    foreach ($pattern in $patterns) {
        Invoke-SafeCommand -Area 'Inicio' -Action "Deshabilitar tareas programadas $pattern" -Command {
            Get-ScheduledTask -TaskName $pattern -ErrorAction SilentlyContinue | Disable-ScheduledTask -ErrorAction SilentlyContinue | Out-Null
        }
    }
}

function Show-InteractiveMenu {
    if ($NonInteractive) { return }
    Write-Host 'IOPTI aplicará el perfil seleccionado. Usa -WhatIf para simular.' -ForegroundColor Cyan
    Write-Host "Perfil: $Profile" -ForegroundColor Cyan
}

function Save-Report {
    $Script:Report['FinishedAt'] = (Get-Date).ToString('o')
    $reportDir = Join-Path $PSScriptRoot '..\reports'
    New-Item -Path $reportDir -ItemType Directory -Force | Out-Null
    $reportPath = Join-Path $reportDir ("iopti-report-{0}.json" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
    $Script:Report | ConvertTo-Json -Depth 5 | Set-Content -Path $reportPath -Encoding UTF8
    Write-Host "Reporte guardado en: $reportPath" -ForegroundColor Cyan
}

if (-not (Test-IsAdministrator)) {
    Add-WarningMessage 'Ejecuta PowerShell como administrador para aplicar todas las optimizaciones.'
}

Show-InteractiveMenu

if ($BackupRegistry) { Backup-RegistryKeys }
if ($CreateRestorePoint) { Enable-RestorePoint }

Optimize-Power
Set-PerformanceTweaks
Disable-StartupBloatwareTasks

if ($CleanTemp -or $Profile -in @('Balanced', 'Aggressive')) { Clear-SystemJunk }
if ($NetworkTweaks -or $Profile -in @('Balanced', 'Aggressive')) { Optimize-NetworkStack }
if ($PrivacyTweaks -or $Profile -in @('Balanced', 'Aggressive')) { Set-PrivacyTweaks }
if ($GamingTweaks -or $Profile -in @('Balanced', 'Aggressive')) { Set-GamingTweaks }
if ($ServiceTweaks -or $Profile -eq 'Aggressive') { Set-ServiceOptimizations }
if ($RunRepair) { Repair-WindowsImage }
if ($OptimizeDrives) { Optimize-StorageVolumes }

Save-Report
Write-Host 'Optimización completada. Reinicia Windows para aplicar todos los cambios.' -ForegroundColor Green
