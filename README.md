**English** · [繁體中文](README.zh-TW.md)

> **Not affiliated with JONSBO.** This is an independent, unofficial
> reimplementation, not a JONSBO product, and is neither endorsed by nor
> connected to JONSBO or its subsidiaries. "JONSBO" is used descriptively
> only, to identify the hardware this software is compatible with.
>
> It was developed solely to achieve interoperability with a USB HID
> device the author owns, by observing the device's interface. It
> contains no JONSBO source code, binaries, firmware, or assets.
>
> Verified only against the specific hardware listed under
> [Tested hardware](#tested-hardware). Behaviour on any other panel is
> unknown and untested — see the [LICENSE](LICENSE) for the full absence
> of warranty.
>
> **Rights holders:** if you believe anything here infringes your rights,
> see [CONTACT.md](CONTACT.md); a message to the address there will be
> addressed promptly.

# JonsPanel: a lightweight driver for JONSBO case displays

My case has a little readout for temperatures, load, fan speeds and the clock. The vendor's app for it is Electron with four child processes and a separate `SystemInfos.exe`, and it used 3.2 % of a CPU core all day to keep those digits moving. JonsPanel sends the same bytes from one console-less .NET process. An older build of it used about 0.7 %.

![CPU use in percent of one core: vendor app 3.2, first JonsPanel build 1.263, optimised JonsPanel build 0.7](docs/img/cpu.png)

The two JonsPanel figures come from the older .NET 8 build. This version has not been measured. They were taken while the PC was 70 to 90 % busy with something else, and the vendor's is an average over 34.4 hours, so read the ratio as approximate. My target was under 0.3 %, which it does not meet. In the same older build, private working set settled at about 29.5 MB (65 MB total, mostly the bundled .NET runtime) after roughly 9 minutes and then stayed flat. [Method and numbers](docs/resource-usage.md).

## It is not a screen

The first hypothesis was a bitmap display driven over the CH340 serial adapter. Both parts were ruled out. The panel is a numeric segment readout on raw **USB HID** (VID `0x5131`, PID `0x2007`), and everything it knows arrives in one small report, sent again every 200 ms. There is no handshake and no checksum.

![Byte map of the 64-byte HID report: header, CPU, GPU, fan, clock, RAM and display setting fields, then zero padding](docs/img/frame.png)

The field layout comes from the vendor app's own partly unminified JavaScript (`app.asar`), written up in [PROTOCOL.md](PROTOCOL.md). `FrameBuilder.cs` reproduces it byte for byte, including a unit-conversion bug in the Fahrenheit path, because I do not know what the firmware expects. A Python prototype (`prototype/test_frame.py`) showed the panel lights up with that frame. That does not prove all 52 fields sit at the right offset.

Checking fields against Windows performance counters and a sensor dump did find two real bugs: the CPU voltage came from a telemetry sensor stuck around 0.23 V instead of the board's real Vcore near 1.3 V, and RAM clock was a plain 0.

## Tested hardware

**Hardware test (2026-12-25):** an earlier test build (.NET 10, PawnIO 2.2.0) ran for 60 seconds on this PC. It found the panel. RAM use matched Windows, and CPU load was in the same range (2 to 6 %). The code changed after that test, and this version has not run on a real PC yet. The other hardware results here come from the older build (.NET 8, LibreHardwareMonitorLib 0.9.4).

The older build was verified end to end on exactly this:

- **Panel:** JONSBO case display, USB HID VID `0x5131` / PID `0x2007`
- **Motherboard:** ASUS TUF GAMING B650M-E WIFI
- **CPU / GPU:** AMD Ryzen 7 7700, AMD Radeon RX 9070 XT
- **OS:** Windows 11, build 26200

Anything else is **untested**. Sensor names differ between boards and Super I/O chips, and `HardwareSensors.cs` matches them by name. On another board, run `JonsboMonitor.exe --dump-sensors` and point the `BestOfSensor(...)` calls at your names.

## Download

Get `JonsPanel-<version>-win-x64.zip` and `SHA256SUMS.txt` from the [releases page](https://github.com/Hydr0neFN/JonsPanel/releases). You do not need to install .NET.

Check the file in PowerShell. The hash must match the line in `SHA256SUMS.txt`.

```powershell
Get-FileHash .\JonsPanel-0.1.0-win-x64.zip -Algorithm SHA256
Get-Content .\SHA256SUMS.txt
```

With the [GitHub CLI](https://cli.github.com) you can also check that GitHub Actions built the file from this repository:

```powershell
gh attestation verify .\JonsPanel-0.1.0-win-x64.zip --repo Hydr0neFN/JonsPanel
```

- The program is not code signed. Windows SmartScreen can show a warning.
- It needs administrator rights, because the sensor library reads CPU and motherboard registers.
- The program has no window. Read `logs\jonsbo-monitor.log` next to the exe.
- To check your setup after the install, run `& "C:\Program Files\JonsPanel\JonsboMonitor.exe" --dump-sensors`, wait a few seconds and open `sensor-dump.txt` next to the exe. The first lines show the program version, the PawnIO state and whether it runs as administrator.
- Tested: an earlier test build for 60 seconds, and the older build for longer, on the hardware under [Tested hardware](#tested-hardware). GitHub Actions also builds the zip, starts the exe on a Windows runner with no panel and no PawnIO, and installs and removes the task.
- Not tested: this version on a real PC, the scheduled task (SYSTEM account) on a real PC, and any other hardware or Windows version.
- The zip has a copy of this README. Its links and pictures work only on [the GitHub page](https://github.com/Hydr0neFN/JonsPanel).

### Start at logon

Close the JONSBO app first: both programs write to the same panel. Then open PowerShell as administrator and run these lines. Change the path of the zip if it is not in Downloads.

```powershell
Expand-Archive "$HOME\Downloads\JonsPanel-0.1.0-win-x64.zip" "C:\Program Files\JonsPanel"
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Program Files\JonsPanel\install.ps1"
```

If `install.ps1` says that the `JONSBO_PC_Monitor` task is not disabled, add `-DisableVendorTask` to the end of the last line.

To update, remove the task, unzip the new version over the old one and install again:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Program Files\JonsPanel\uninstall.ps1"
Expand-Archive -Force "$HOME\Downloads\JonsPanel-<version>-win-x64.zip" "C:\Program Files\JonsPanel"
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Program Files\JonsPanel\install.ps1"
```

To remove the program, run `uninstall.ps1` as above and delete the folder.

The task runs the program as SYSTEM. For that reason `install.ps1` refuses a folder that a normal account can change, for example Downloads or a normal folder on a second drive. It also refuses a link. Do not move files or an old folder to `C:\Program Files`: they can keep their old rights. Unzip there, as above.

## PawnIO

CPU temperature, CPU power, CPU clock, CPU voltage and the motherboard fans need the [PawnIO](https://pawnio.eu) driver, version 2.0 or later. JonsPanel does not include it and does not install it. Get it from <https://pawnio.eu>, or run:

```powershell
winget install namazso.PawnIO
```

Then sign out and in again. The program looks for PawnIO only when it starts, and the task starts it again at each logon.

Without PawnIO the program still runs. CPU load, the GPU values, RAM used and total, RAM clock, date and time work. CPU temperature, CPU power, CPU clock, CPU voltage, CPU fan and case fan show 0. The log says this at start. This comes from the source code and from a Windows runner, not from a real PC.

## Build and install

You need the .NET 10 SDK.

```powershell
cd src\JonsboMonitor
dotnet publish -c Release -r win-x64 --self-contained true
cd ..\..
```

Then open PowerShell as administrator, `cd` to the repo folder and run:

```powershell
$dir = "C:\Program Files\JonsPanel"
New-Item -ItemType Directory -Force $dir
Copy-Item src\JonsboMonitor\bin\Release\net10.0-windows\win-x64\publish\JonsboMonitor.exe, install.ps1, uninstall.ps1 $dir
powershell -NoProfile -ExecutionPolicy Bypass -File "$dir\install.ps1"    # remove again with uninstall.ps1
```

`install.ps1` creates and starts a scheduled task, `JonsboMonitorAlt`, that runs the exe as SYSTEM at logon (the sensor library needs administrator rights, and PawnIO for some values). It refuses a folder that a normal account can change. It also refuses to install while the vendor's `JONSBO_PC_Monitor` task is enabled, since both would fight over the device; `-DisableVendorTask` disables it for you.

Options of the exe: `--interval-ms=N` (resend, default 200), `--sensor-ms=N` (sensor refresh, default 2000; fan speeds and CPU voltage at most once every 5000), `--fahrenheit`. The task starts the exe without options. To add one, open Task Scheduler, edit the action of `JonsboMonitorAlt` and write it under "Add arguments". It works from the next logon. The next `install.ps1` removes it again.

The log is `logs/jonsbo-monitor.log` next to the exe. More in [build notes](docs/build.md), [runtime behaviour](docs/runtime.md) and [file layout](docs/layout.md).

## Limits and open items

- **Fan mapping is unverified.** "CPU fan" and "case fan" are the first two spinning fans of the Super I/O chip. If the CPU fan stops, the case fan takes its place. If they are swapped, swap `fanRpms[0]` and `fanRpms[1]`.
- **More than one GPU:** the last one in the list of the sensor library is shown. The order is AMD, NVIDIA, Intel, so on an Intel CPU this can be the integrated GPU.
- **RAM clock** is shown as the data rate (6000 for DDR5-6000), the way Task Manager labels it.
- **The 200 ms resend** has to continue: the panel does not hold the last frame and goes dark when the program stops. Whether a slower resend also works is not tested.

Details: [known issues](docs/known-issues.md).

## License

This project's own code is under the [Apache License 2.0](LICENSE). Third-party parts in the program keep their own licences, see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). It is an independent reimplementation of a wire protocol observed while interoperating with JONSBO hardware; no JONSBO source code is included in this repository. `PROTOCOL.md` describes the observed byte-level behaviour in prose. `FrameBuilder.cs` reproduces the *behaviour* byte-for-byte because the panel firmware expects exact byte values. "JONSBO" is used only to identify the hardware this project works with. See [LICENSE](LICENSE).
