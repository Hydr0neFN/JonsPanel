[English](README.md) · **繁體中文**

> **與 JONSBO 無關聯。** 這是獨立、非官方的重新實作，並非 JONSBO 產品，也未獲
> JONSBO 或其子公司認可，與其沒有任何關聯。「JONSBO」只拿來描述這套軟體相容的
> 硬體。
>
> 開發目的只有一個：跟作者自己擁有的 USB HID 裝置互通。做法是觀察裝置的介面。
> 內容不含任何 JONSBO 原始碼、二進位檔、韌體或資產。
>
> 只針對 [測試硬體](#測試硬體) 列出的那一組硬體驗證過。換成其他面板，行為未知，
> 也沒測過 —— 完整的免責（不提供保固）聲明請看 [LICENSE](LICENSE)。
>
> **權利持有人：** 若您認為這裡有任何內容侵犯您的權利，請看
> [CONTACT.md](CONTACT.md)，我們會儘快處理。

# JonsPanel：JONSBO 機殼小螢幕的輕量驅動程式

我的機殼上有一塊小面板，顯示溫度、負載、風扇轉速和時間。原廠程式是 Electron，帶著四個子行程，外加一個 `SystemInfos.exe`，為了讓那幾個數字一直跳，整天吃掉一個 CPU 核心的 3.2%。JonsPanel 用一個沒有視窗的 .NET 程式送同樣的位元組，舊版實測大約 0.7%。

![CPU 用量（單一核心百分比）：原廠程式 3.2，JonsPanel 第一版 1.263，最佳化後 0.7](docs/img/cpu.png)

JonsPanel 的兩個數字都是舊的 .NET 8 版量的，目前這一版還沒量過。量的時候電腦同時忙著別的事，負載 70% 到 90%；原廠那個則是 34.4 小時的平均，所以倍數看個大概就好。原本的目標是 0.3% 以下，沒有達到。同樣是舊版，private working set 大約跑 9 分鐘後穩定在 29.5 MB（total 65 MB，多半是一起打包的 .NET runtime），之後不再增加。[量法與數字](docs/resource-usage.zh-TW.md)。

## 它根本不是螢幕

一開始先假設它是走 CH340 序列介面的點陣螢幕，查過之後，兩樣都不是。它是一塊數字段碼顯示器，走原生 **USB HID**（VID `0x5131`、PID `0x2007`），它要顯示的東西全裝在一個小封包裡，每 200 ms 重送一次。沒有交握，也沒有 checksum。

![64 位元組 HID 報告的欄位圖：標頭、CPU、GPU、風扇、時鐘、記憶體、顯示設定，最後補零](docs/img/frame.png)

欄位配置是從原廠程式裡部分沒壓縮的 JavaScript（`app.asar`）讀出來的，整理在 [PROTOCOL.md](PROTOCOL.md)。`FrameBuilder.cs` 逐位元組照做，連華氏換算裡的一個單位 bug 也保留，因為不知道韌體到底期待什麼。Python 原型（`prototype/test_frame.py`）確認過送這個封包面板會亮，但這不代表 52 個欄位每個位移都對。

不過拿 Windows 效能計數器和感測器傾印逐欄比對，抓到兩個真的 bug：CPU 電壓讀到一個卡在 0.23 V 左右的遙測感測器，主機板真正的 Vcore 是 1.3 V 上下；記憶體時脈則一直是 0。

## 測試硬體

**實機測試（2026-12-25）：** 發佈前的測試版（.NET 10、PawnIO 2.2.0）在這台電腦上跑了 60 秒，抓得到面板，記憶體用量和 Windows 顯示的一樣，CPU 使用率也在同一個範圍（2% 到 6%）。其他實機結果來自舊版（.NET 8、LibreHardwareMonitorLib 0.9.4）。

只在這一組上完整驗證過：

- **面板：** JONSBO 機殼螢幕，USB HID VID `0x5131` / PID `0x2007`
- **主機板：** ASUS TUF GAMING B650M-E WIFI
- **CPU／GPU：** AMD Ryzen 7 7700、AMD Radeon RX 9070 XT
- **作業系統：** Windows 11 build 26200

其他硬體都**沒測過**。不同主機板、不同 Super I/O 晶片的感測器名稱不一樣，`HardwareSensors.cs` 是靠名稱比對找的。換一張板子就跑 `JonsboMonitor.exe --dump-sensors`，再把 `BestOfSensor(...)` 改成你機器上的感測器名稱。

## 下載

到 [releases 頁面](https://github.com/Hydr0neFN/JonsPanel/releases)下載 `JonsPanel-<version>-win-x64.zip` 和 `SHA256SUMS.txt`。不用另外安裝 .NET。

在 PowerShell 檢查檔案。雜湊值要和 `SHA256SUMS.txt` 裡的一樣。

```powershell
Get-FileHash .\JonsPanel-0.1.0-win-x64.zip -Algorithm SHA256
Get-Content .\SHA256SUMS.txt
```

有裝 [GitHub CLI](https://cli.github.com) 的話，還可以確認這個檔案是 GitHub Actions 用這個 repo 建置出來的：

```powershell
gh attestation verify .\JonsPanel-0.1.0-win-x64.zip --repo Hydr0neFN/JonsPanel
```

- 程式沒有程式碼簽章，Windows SmartScreen 可能會跳警告。
- 需要系統管理員權限，因為感測器函式庫要讀 CPU 和主機板的暫存器。
- 要在登入時自動啟動，先建立新資料夾 `C:\Program Files\JonsPanel`，把 zip 解壓縮到裡面。再用系統管理員身分開 PowerShell，切到那個資料夾，執行 `powershell -ExecutionPolicy Bypass -File .\install.ps1`。要移除就用同樣方式執行 `uninstall.ps1`。
- 排程工作會用 SYSTEM 帳號執行程式，所以一般帳號改得動的資料夾（例如「下載」），`install.ps1` 一律不裝。也不要把舊資料夾直接搬進 `C:\Program Files`，它可能還留著原本的權限。
- 要更新版本，先執行 `uninstall.ps1`，換掉檔案，再執行一次 `install.ps1`。
- 程式沒有視窗。log 在 exe 旁邊的 `logs\jonsbo-monitor.log`。
- 要檢查環境，執行 `.\JonsboMonitor.exe --dump-sensors`，等幾秒，再打開 exe 旁邊的 `sensor-dump.txt`。開頭幾行是程式版本、PawnIO 狀態，以及是否用系統管理員權限執行。
- 測過：在[測試硬體](#測試硬體)那台電腦上，發佈前的測試版跑了 60 秒，舊版跑過更長的時間。GitHub Actions 另外會建置 zip，在沒有面板、沒裝 PawnIO 的 Windows runner 上啟動 exe，並安裝、移除排程工作。
- 沒測過：在真的電腦上用排程工作（SYSTEM 帳號）執行，以及其他硬體和 Windows 版本。
- zip 裡附的是英文版 README，裡面的連結和圖片要到 [GitHub 頁面](https://github.com/Hydr0neFN/JonsPanel)才能看。

## PawnIO

CPU 溫度、功耗、時脈、電壓和主機板風扇轉速，需要 [PawnIO](https://pawnio.eu) 驅動程式 2.0 以上版本。JonsPanel 沒有附上它，也不會幫你安裝。請到 <https://pawnio.eu> 下載，或執行：

```powershell
winget install namazso.PawnIO
```

裝好後重新啟動 JonsboMonitor。

沒裝 PawnIO 程式照樣能跑。CPU 負載、GPU 各項數值、記憶體用量和總量、記憶體時脈、日期和時間都正常。CPU 溫度、功耗、時脈、電壓、CPU 風扇和機殼風扇會顯示 0。程式啟動時會在 log 寫明。以上是看原始碼、加上在 Windows runner 上跑過得到的結果，還沒在真的電腦上試過。

## 建置與安裝

需要 .NET 10 SDK。

```powershell
cd src\JonsboMonitor
dotnet publish -c Release -r win-x64 --self-contained true
cd ..\..
```

接著用系統管理員身分開 PowerShell：

```powershell
$dir = "C:\Program Files\JonsPanel"
New-Item -ItemType Directory -Force $dir
Copy-Item src\JonsboMonitor\bin\Release\net10.0-windows\win-x64\publish\JonsboMonitor.exe, install.ps1, uninstall.ps1 $dir
powershell -ExecutionPolicy Bypass -File "$dir\install.ps1"    # 要移除就跑 uninstall.ps1
```

`install.ps1` 會建立並啟動排程工作 `JonsboMonitorAlt`，登入時用 SYSTEM 帳號執行（感測器函式庫需要系統管理員權限，部分數值還需要 PawnIO）。一般帳號改得動的資料夾，它不會裝。原廠的 `JONSBO_PC_Monitor` 工作還啟用時它會拒絕安裝，因為兩邊會搶同一個裝置；加 `-DisableVendorTask` 就由它代為停用。

參數：`--interval-ms=N`（重送間隔，預設 200）、`--sensor-ms=N`（感測器更新，預設 2000）、`--fahrenheit`。log 在 exe 旁邊的 `logs/jonsbo-monitor.log`。其他見[建置說明](docs/build.zh-TW.md)、[執行行為](docs/runtime.zh-TW.md)和[檔案配置](docs/layout.zh-TW.md)。

## 限制與待辦

- **風扇對應還沒驗證。** 「CPU 風扇」和「機殼風扇」取的是 Super I/O 晶片上前兩個有在轉的風扇，CPU 風扇一停，機殼風扇就會補到它的位置。如果相反，把 `fanRpms[0]` 和 `fanRpms[1]` 對調。
- **有好幾張 GPU 時**，顯示的是感測器函式庫列出的最後一張。順序是 AMD、NVIDIA、Intel，所以用 Intel CPU 的電腦可能會顯示內顯。
- **記憶體時脈**顯示的是資料速率（DDR5-6000 顯示 6000），跟工作管理員的標法一樣。
- **每 200 ms 重送一次**這個機制不能拿掉：面板不會保留上一個畫面，程式一停就變黑。能不能放慢還沒測。

細節見[已知問題](docs/known-issues.zh-TW.md)。

## 授權

本專案自己的程式碼[採用 Apache License 2.0 授權](LICENSE)。程式裡的第三方元件維持各自的授權，見 [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)。這是跟 JONSBO 硬體互通時觀察到的
傳輸協定所做的獨立重新實作，不含任何 JONSBO 原始碼。`PROTOCOL.md` 用文字描述
觀察到的位元組行為。`FrameBuilder.cs` 逐位元組重現*行為*，因為面板韌體就是要求
精確的位元組值。「JONSBO」只用來標示本專案相容的硬體。詳見 [LICENSE](LICENSE)。
