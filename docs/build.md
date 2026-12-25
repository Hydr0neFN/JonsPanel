# Build and install

[Back to README](../README.md)

## Building

Requires the **.NET 10 SDK** (not just the runtime), for example from
`winget install Microsoft.DotNet.SDK.10`. The release workflow uses SDK
10.0.405.

```powershell
cd src\JonsboMonitor
dotnet publish -c Release -r win-x64 --self-contained true
# Output: src\JonsboMonitor\bin\Release\net10.0-windows\win-x64\publish\JonsboMonitor.exe
```

Targets `net10.0-windows`, not plain `net10.0`. This app is Windows-only
anyway (HID device access, elevation manifest, win-x64 RID), and the
`-windows` TFM tags the assembly `SupportedOSPlatform("windows")` so the
WMI calls used by the RAM-clock fallback (see
[known issues](known-issues.md)) don't need per-call warning suppression.

## Installing

In PowerShell as administrator, from the repo root, after publishing:

```powershell
$dir = "C:\Program Files\JonsPanel"
New-Item -ItemType Directory -Force $dir
Copy-Item src\JonsboMonitor\bin\Release\net10.0-windows\win-x64\publish\JonsboMonitor.exe, install.ps1, uninstall.ps1 $dir
powershell -ExecutionPolicy Bypass -File "$dir\install.ps1"
```

For a release, unzip it into that folder and run `install.ps1` there.

The task runs as SYSTEM, so `install.ps1` refuses a folder that a normal
account can change, for example Downloads or a clone in your profile. Do not
move an old folder to `C:\Program Files`: it can keep its old rights. To
update, run `uninstall.ps1`, replace the files and run `install.ps1` again.

CPU temperature, power, clock, voltage and the motherboard fans also need
[PawnIO](https://pawnio.eu) 2.0 or later (`winget install namazso.PawnIO`).
The script does not install it.

This registers (and immediately starts) a Scheduled Task named
`JonsboMonitorAlt` that launches `JonsboMonitor.exe` at logon as SYSTEM
(LibreHardwareMonitorLib needs administrator rights to read MSR/SMBus/Super
I/O sensors through PawnIO) and with no console window. The program keeps
running after you sign out, and each logon starts it again.

It deliberately does **not** touch, re-enable, or otherwise interact with
the original `JONSBO_PC_Monitor` scheduled task by default, which stays
disabled. `install.ps1` **asserts** (refuses to install, does not just
warn) if it finds that task still enabled, since running both at once
means two processes fighting over the same USB device. Pass
`-DisableVendorTask` if you want the script to disable it for you instead
of doing that by hand first.

```powershell
.\uninstall.ps1   # removes the JonsboMonitorAlt task and stops the process
```
