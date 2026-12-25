# Runtime behaviour

[Back to README](../README.md)

- Auto-detects the panel by VID `0x5131` / PID `0x2007` — no hardcoded COM
  port, and no dependency on which USB hub/port it's plugged into.
- If the device isn't found (unplugged, or a different JONSBO SKU), it
  retries every 5 seconds and logs each attempt. It never busy-spins.
- Without PawnIO it writes one log line at start (missing values, how to
  install PawnIO) and keeps running. The missing values show 0. After
  installing PawnIO, sign out and in again: the program looks for it only
  when it starts.
- Sensor values refresh every 2000ms by default (the vendor app polls every
  1000ms), but fan speeds and the board's Vcore at most once every 5000ms; the
  HID frame is resent every 200ms by default (this one matches the vendor app —
  `getSendIntervalTime()` returns a constant `200` in `device_hid.js`).
- `--interval-ms=N` / `--sensor-ms=N` / `--fahrenheit` CLI flags override
  the defaults. The scheduled task starts the exe without them; the
  [README](../README.md#build-and-install) says how to add one. **The resend has to continue:** the panel does not hold the
  last frame and goes dark when the program stops. Whether an interval
  longer than 200ms also works is not tested.
- Logs to `logs/jonsbo-monitor.log` next to the exe. Past ~5MB it deletes
  the file and starts a new one. Built as `WinExe` (not `Exe`), so it opens
  no console window, and a start from a terminal prints nothing there. Read
  the log file.
- **Single-instance guard:** on startup the process takes a named mutex
  (`Global\JonsboMonitorAlt`). If another real instance still holds it
  after 10 seconds, the new one logs that fact and exits (exit code 2)
  rather than fighting over the same USB device. The wait is for the
  restart at logon, where the old process ends a moment after the new one
  starts. Pass `--allow-multiple` to skip the check
  (testing only). The `--dump-sensors` and `--bench-seconds` diagnostic
  flags are exempt from the guard by design — they read sensors
  only, return before the HID device is ever opened, and never write to
  the panel, so they're safe to run alongside the real instance.
