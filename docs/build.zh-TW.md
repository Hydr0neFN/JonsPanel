# 建置與安裝

[回到 README](../README.zh-TW.md)

## 建置

需要 **.NET 10 SDK**（只有 runtime 不夠），例如用
`winget install Microsoft.DotNet.SDK.10` 安裝。發佈流程用的是 SDK 10.0.405。

```powershell
cd src\JonsboMonitor
dotnet publish -c Release -r win-x64 --self-contained true
# Output: src\JonsboMonitor\bin\Release\net10.0-windows\win-x64\publish\JonsboMonitor.exe
```

專案目標是 `net10.0-windows`，刻意不用單純的 `net10.0`。這支程式本來就只跑 Windows
（HID 存取、權限提升 manifest、win-x64 RID），而 `-windows` TFM 會把組件標成
`SupportedOSPlatform("windows")`，這樣 RAM 時脈後備那段 WMI 呼叫（見
[已知問題](known-issues.zh-TW.md)）就不用逐一壓警告。

## 安裝

建置完，用系統管理員身分開 PowerShell，在 repo 根目錄執行：

```powershell
$dir = "C:\Program Files\JonsPanel"
New-Item -ItemType Directory -Force $dir
Copy-Item src\JonsboMonitor\bin\Release\net10.0-windows\win-x64\publish\JonsboMonitor.exe, install.ps1, uninstall.ps1 $dir
powershell -ExecutionPolicy Bypass -File "$dir\install.ps1"
```

如果是下載的 release，把 zip 解壓縮到那個資料夾，在裡面執行 `install.ps1` 就好。

排程工作會用 SYSTEM 帳號執行，所以一般帳號改得動的資料夾（例如「下載」，或放在
個人資料夾裡的 clone），`install.ps1` 一律不裝。也不要把舊資料夾直接搬進
`C:\Program Files`，它可能還留著原本的權限。要更新版本，先執行 `uninstall.ps1`，
換掉檔案，再執行一次 `install.ps1`。

CPU 溫度、功耗、時脈、電壓和主機板風扇轉速，還需要
[PawnIO](https://pawnio.eu) 2.0 以上版本（`winget install namazso.PawnIO`）。
指令碼不會幫你安裝。

這個指令碼會註冊並立刻啟動一個叫 `JonsboMonitorAlt` 的排程工作。登入時啟動
`JonsboMonitor.exe`，用 SYSTEM 帳號執行（LibreHardwareMonitorLib 要有系統管理員
權限，才能透過 PawnIO 讀 MSR/SMBus/Super I/O 感測器），而且不開主控台視窗。登出後
程式會繼續跑，每次登入會重新啟動一次。

預設情況下，它不會碰、也不會重新啟用原廠的 `JONSBO_PC_Monitor` 排程工作，那個
工作維持停用。`install.ps1` 如果發現它還開著，會直接**斷言失敗**（拒絕安裝，
不只是跳警告），因為兩個一起跑就是兩個程序搶同一個 USB 裝置。要讓指令碼代為
停用，請加 `-DisableVendorTask`，不然就自己先手動關掉。

```powershell
.\uninstall.ps1   # removes the JonsboMonitorAlt task and stops the process
```
