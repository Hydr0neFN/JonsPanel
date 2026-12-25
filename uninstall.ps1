<#
.SYNOPSIS
  Removes the JonsboMonitorAlt scheduled task and stops the running process.

.DESCRIPTION
  Only ever touches the "JonsboMonitorAlt" task created by install.ps1,
  never the vendor's "JONSBO_PC_Monitor" task, which this project does not
  manage and leaves exactly as found (disabled).
#>
#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"

$taskName = "JonsboMonitorAlt"

$task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
if ($task) {
    Stop-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
    Write-Host "Removed scheduled task '$taskName'."
} else {
    Write-Host "Scheduled task '$taskName' not found (already removed?)."
}

# Wait for the end: an update replaces the exe right after this script.
$running = Get-Process -Name "JonsboMonitor" -ErrorAction SilentlyContinue
if ($running) {
    Write-Host "Stopping the running JonsboMonitor.exe..."
    $running | Stop-Process -Force -ErrorAction SilentlyContinue
    $running | Wait-Process -Timeout 10
}

Write-Host "Done. The panel stays dark until you run install.ps1 again or enable the original JONSBO_PC_Monitor task yourself."
