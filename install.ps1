<#
.SYNOPSIS
  Installs JonsboMonitor as a Scheduled Task that starts at logon.

.DESCRIPTION
  Registers a Scheduled Task named "JonsboMonitorAlt" (deliberately NOT the
  same name as the vendor's "JONSBO_PC_Monitor" task, which stays disabled
  and untouched) that starts the self-contained JonsboMonitor.exe at user
  logon, with no console window.

  The task runs as SYSTEM, not as the user. LibreHardwareMonitorLib needs
  administrator rights. An elevated process of the user would still use the
  user's PATH, TEMP and environment variables, and any program of that user
  can change those and so get administrator rights.

  For the same reason this script refuses a folder that a normal account can
  change. Use a folder in C:\Program Files.

  A scheduled task was chosen over a Windows Service because it needs no
  Service Control Manager registration and is trivially un-installed with
  one Unregister-ScheduledTask call.

.PARAMETER PublishDir
  Directory containing JonsboMonitor.exe. Defaults to the folder of this
  script.
#>
#Requires -RunAsAdministrator
param(
    [string]$PublishDir = $PSScriptRoot,

    # Opt-in only: if the vendor task is found enabled, disable it ourselves
    # instead of just refusing to install. Off by default: disabling someone
    # else's task is not something this script does silently.
    [switch]$DisableVendorTask
)

$ErrorActionPreference = "Stop"

$exePath = Join-Path $PublishDir "JonsboMonitor.exe"
if (-not (Test-Path -LiteralPath $exePath)) {
    Write-Error "JonsboMonitor.exe not found at '$exePath'. Unzip the release into a folder in C:\Program Files and run install.ps1 from there. For your own build see docs/build.md."
    exit 1
}
$PublishDir = (Get-Item -LiteralPath $PublishDir).FullName
$exePath = Join-Path $PublishDir "JonsboMonitor.exe"

$taskName = "JonsboMonitorAlt"

# Whoever can change the exe can run code as SYSTEM through the task. The same
# goes for the folder and all that is in it (DLLs, logs), and for a folder
# above it that someone can rename and replace.
function Assert-ProtectedFolder {
    # FileSystemRights as numbers, because it has no names for GENERIC_ALL and
    # GENERIC_WRITE.
    $takeOver = 0x100C0040   # delete children, change permissions, take ownership, all
    $delete = 0x00010000
    $write = 0x40000116

    Assert-Protected $PublishDir ($takeOver -bor $delete -bor $write)
    for ($up = (Get-Item -LiteralPath $PublishDir).Parent; $up; $up = $up.Parent) {
        # Nobody can rename the root of a drive.
        $rights = if ($up.Parent) { $takeOver -bor $delete } else { $takeOver }
        Assert-Protected $up.FullName $rights -IsAbove
    }
    foreach ($item in Get-ChildItem -LiteralPath $PublishDir -Recurse -Force) {
        Assert-Protected $item.FullName ($takeOver -bor $delete -bor $write)
    }
}

function Assert-Protected([string]$Path, [int]$Rights, [switch]$IsAbove) {
    # SYSTEM, Administrators, CREATOR OWNER, TrustedInstaller. SIDs, because
    # Windows translates the names.
    $trusted = "S-1-5-18", "S-1-5-32-544", "S-1-3-0",
        "S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464"
    $sidType = [System.Security.Principal.SecurityIdentifier]

    # The checks below follow the text of the path. Behind a link is another
    # folder, and nobody checked the folders above that one.
    if ((Get-Item -LiteralPath $Path -Force).Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
        throw "Refusing to install: '$Path' is a link. Use a real folder, for example C:\Program Files\JonsPanel."
    }

    $acl = Get-Acl -LiteralPath $Path
    $sids = @($acl.GetOwner($sidType))
    foreach ($rule in $acl.GetAccessRules($true, $true, $sidType)) {
        if ($rule.AccessControlType -ne "Allow") { continue }
        if (-not ([int]$rule.FileSystemRights -band $Rights)) { continue }
        # A rule only for new files and folders says nothing about a folder above.
        if ($IsAbove -and ($rule.PropagationFlags -band 2)) { continue }
        $sids += $rule.IdentityReference
    }
    $others = @($sids | Where-Object { $_.Value -notin $trusted })
    if (-not $others.Count) { return }

    $names = foreach ($sid in $others) {
        # A deleted account has no name.
        try { $sid.Translate([System.Security.Principal.NTAccount]).Value } catch { $sid.Value }
    }
    $names = ($names | Select-Object -Unique) -join ", "
    throw "Refusing to install: '$Path' can be changed by $names. The task runs as SYSTEM, so a program with normal rights could replace the exe and take over the PC. Unzip the release straight into a new folder in C:\Program Files, as the README shows, and run install.ps1 from there. Files that you move there can keep their old rights."
}

# Assert (not just warn) that the vendor's task stays disabled. Both apps
# fight over the same USB device, and install.ps1 must never be the thing
# that lets the vendor task run alongside this replacement.
function Assert-VendorTaskDisabled {
    $vendorTask = Get-ScheduledTask -TaskName "JONSBO_PC_Monitor" -ErrorAction SilentlyContinue
    if (-not $vendorTask) {
        Write-Host "Vendor task 'JONSBO_PC_Monitor' not present. OK."
        return
    }
    if ($vendorTask.State -eq "Disabled") {
        Write-Host "Vendor task 'JONSBO_PC_Monitor' is Disabled. OK."
        return
    }

    if ($DisableVendorTask) {
        Write-Host "Vendor task 'JONSBO_PC_Monitor' is $($vendorTask.State). Disabling it (-DisableVendorTask was passed)."
        Disable-ScheduledTask -TaskName "JONSBO_PC_Monitor" -ErrorAction Stop | Out-Null
        $recheck = (Get-ScheduledTask -TaskName "JONSBO_PC_Monitor").State
        if ($recheck -ne "Disabled") {
            throw "Tried to disable JONSBO_PC_Monitor but its state is still '$recheck'. Refusing to install: the two apps would fight over the same USB device."
        }
        Write-Host "Vendor task confirmed Disabled."
        return
    }

    throw "JONSBO_PC_Monitor scheduled task is NOT disabled (state: $($vendorTask.State)). Refusing to install: running both apps at once will fight over the same USB device. Disable it yourself, or re-run with -DisableVendorTask to have this script disable it for you."
}

Assert-ProtectedFolder
Assert-VendorTaskDisabled

$action = New-ScheduledTaskAction -Execute $exePath -WorkingDirectory $PublishDir
$trigger = New-ScheduledTaskTrigger -AtLogOn
$principal = New-ScheduledTaskPrincipal -UserId "S-1-5-18" -LogonType ServiceAccount -RunLevel Highest
$settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -StartWhenAvailable `
    -RestartCount 3 `
    -RestartInterval (New-TimeSpan -Minutes 1) `
    -ExecutionTimeLimit ([TimeSpan]::Zero) `
    -Hidden
# 3 = StopExisting (the cmdlet has no name for it): each logon starts the
# program again. A SYSTEM process survives a sign-out, and a GPU library can
# stop working in it then (AMD documents this for ADLX in a service).
$settings.CimInstanceProperties["MultipleInstances"].Value = 3

if (Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue) {
    Write-Host "Task '$taskName' already exists, replacing it."
    Stop-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
}

# A process that still runs keeps the panel, and the new one would exit.
$running = Get-Process -Name "JonsboMonitor" -ErrorAction SilentlyContinue
if ($running) {
    Write-Host "Stopping the running JonsboMonitor.exe..."
    $running | Stop-Process -Force -ErrorAction SilentlyContinue
    $running | Wait-Process -Timeout 10
}

Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger `
    -Principal $principal -Settings $settings `
    -Description "Lightweight native replacement for JONSBO PC Monitor (see README.md). Drives the case display over USB HID directly; no Electron." `
    | Out-Null

Write-Host "Installed scheduled task '$taskName'."
Write-Host "Starting it now (it will also auto-start at every future logon)..."
Start-ScheduledTask -TaskName $taskName

Start-Sleep -Seconds 2
$state = (Get-ScheduledTask -TaskName $taskName).State
Write-Host "Task state: $state"
Write-Host "Log file: $PublishDir\logs\jonsbo-monitor.log"

# Final assertion, not just the pre-check: confirm nothing during this run
# re-enabled the vendor task out from under us.
Assert-VendorTaskDisabled
