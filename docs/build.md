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

`nuget.config` at the repo root points package restore at `./packages`
inside this project folder rather than the machine-wide NuGet cache.

## Installing

```powershell
# from the repo root, after publishing
.\install.ps1

# from an unzipped release folder (the exe is next to the script)
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

CPU temperature, power, clock, voltage and the motherboard fans also need
[PawnIO](https://pawnio.eu) 2.0 or later (`winget install namazso.PawnIO`).
The script does not install it.

This registers (and immediately starts) a Scheduled Task named
`JonsboMonitorAlt` that launches `JonsboMonitor.exe` at logon, elevated
(required — LibreHardwareMonitorLib needs administrator rights to read
MSR/SMBus/Super I/O sensors through PawnIO) and with no console window.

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
