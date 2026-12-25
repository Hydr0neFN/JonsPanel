# 建置與安裝

[回到 README](../README.zh-TW.md)

## 建置

需要 **.NET 10 SDK**（只裝 runtime 不夠），可以用 `winget install Microsoft.DotNet.SDK.10` 安裝。發佈流程用的是 SDK 10.0.405。

```powershell
cd src\JonsboMonitor
dotnet publish -c Release -r win-x64 --self-contained true
# Output: src\JonsboMonitor\bin\Release\net10.0-windows\win-x64\publish\JonsboMonitor.exe
```

target framework 刻意設成 `net10.0-windows`，不用單純的 `net10.0`。這支程式本來就只能在 Windows 上跑（HID 存取、權限提升 manifest、win-x64 RID），而 `-windows` TFM 會把組件標成 `SupportedOSPlatform("windows")`。讀記憶體時脈的備用做法是 WMI（見[已知問題](known-issues.zh-TW.md)），組件有這個標記，呼叫 WMI 的程式碼就不必一個個壓警告。

## 安裝

建置完，用系統管理員身分開 PowerShell，`cd` 到 repo 的資料夾，執行：

```powershell
$dir = "C:\Program Files\JonsPanel"
New-Item -ItemType Directory -Force $dir
Copy-Item src\JonsboMonitor\bin\Release\net10.0-windows\win-x64\publish\JonsboMonitor.exe, install.ps1, uninstall.ps1 $dir
powershell -NoProfile -ExecutionPolicy Bypass -File "$dir\install.ps1"
```

如果你下載的是 release，請看 README 的[登入時自動啟動](../README.zh-TW.md#登入時自動啟動)。

排程工作會用 SYSTEM 帳號執行，所以程式如果放在一般帳號改得動的資料夾（例如「下載」，或個人資料夾裡的 clone），`install.ps1` 會拒絕安裝。請照上面的指令把檔案複製到 `C:\Program Files`。不要用搬的，原本的權限可能會跟著過去。要更新版本，先執行 `uninstall.ps1`，複製新檔案，再執行一次 `install.ps1`。

要讀 CPU 溫度、功耗、時脈、電壓和主機板風扇轉速，還得裝 [PawnIO](https://pawnio.eu) 2.0 以上版本（`winget install namazso.PawnIO`）。指令碼不會幫你裝。

指令碼會註冊排程工作 `JonsboMonitorAlt` 並立刻啟動。這個工作會在登入時用 SYSTEM 帳號啟動 `JonsboMonitor.exe`，不開主控台視窗。用 SYSTEM 是因為 LibreHardwareMonitorLib 要有系統管理員權限，才能透過 PawnIO 讀 MSR/SMBus/Super I/O 感測器。登出後程式會繼續跑，每次登入會重新啟動一次。

指令碼預設完全不會去動原廠的 `JONSBO_PC_Monitor` 排程工作，但這個工作必須維持停用。`install.ps1` 如果發現這個工作還啟用著，會直接**拒絕安裝**（不只是跳警告），因為兩個程式同時跑會搶同一個 USB 裝置。可以自己先手動停用，或加上 `-DisableVendorTask` 讓指令碼幫你停用。

```powershell
# 移除 JonsboMonitorAlt 排程工作，並結束程式
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Program Files\JonsPanel\uninstall.ps1"
```
