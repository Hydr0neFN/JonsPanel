[English](README.md) · **繁體中文**

> **本專案和 JONSBO 無關。** 這是第三方自行重寫的非官方版本，不是 JONSBO 的產品，沒有獲得 JONSBO 或其子公司認可，雙方也沒有任何關係。「JONSBO」這個名稱只用來說明這套軟體相容的硬體。
>
> 開發目的只有一個：讓程式能和我自己的 USB HID 裝置互通。做法是觀察這個裝置的通訊介面。內容不含任何 JONSBO 原始碼、二進位檔、韌體或素材。
>
> 只在[測試硬體](#測試硬體)列出的那組硬體上驗證過。換成其他面板會怎樣，我不知道，也沒測過。本軟體不提供任何保固，完整聲明請看 [LICENSE](LICENSE)。
>
> **權利持有人：** 若您認為這裡有任何內容侵犯您的權利，請照 [CONTACT.md](CONTACT.md) 上的方式聯絡，收到後會儘快處理。

# JonsPanel：JONSBO 機殼顯示面板的輕量驅動程式

我的機殼上有一塊小面板，顯示溫度、負載、風扇轉速和時間。原廠程式是用 Electron 寫的，帶著四個子行程，外加一個 `SystemInfos.exe`，為了讓那幾個數字一直跳，整天吃掉一個 CPU 核心的 3.2%。JonsPanel 只跑一個沒有視窗的 .NET 行程，送出的位元組完全一樣，舊版實測只用大約 0.7%。

![CPU 用量（單一核心百分比）：原廠程式 3.2，JonsPanel 第一版 1.263，最佳化後 0.7](docs/img/cpu.png)

JonsPanel 的兩個數字都是舊的 .NET 8 版量的，目前這一版還沒量過。量的時候電腦同時忙著別的事，負載 70% 到 90%；原廠的數字則是 34.4 小時的平均，所以倍數看個大概就好。原本的目標是 0.3% 以下，沒有達到。記憶體也是用舊版量的：跑大約 9 分鐘後，private working set 穩定在 29.5 MB 左右（total 65 MB，多半是一起打包的 .NET runtime），之後不再增加。詳見[量法與數字](docs/resource-usage.zh-TW.md)。

## 這塊面板根本不是螢幕

我一開始以為這是走 CH340 序列介面的點陣螢幕，查了才發現兩點都猜錯。其實是段碼式的數字顯示器，走原生 **USB HID**（VID `0x5131`、PID `0x2007`），要顯示的內容全包在一個小封包裡，每 200 ms 重送一次。沒有交握，也沒有 checksum。

![64 位元組 HID 封包的欄位圖：標頭、CPU、GPU、風扇、時鐘、記憶體、顯示設定，最後補零](docs/img/frame.png)

原廠程式（`app.asar`）裡有一部分 JavaScript 沒壓縮，欄位配置就是從那裡讀出來的，整理在 [PROTOCOL.md](PROTOCOL.md)。`FrameBuilder.cs` 逐位元組照做。因為不確定韌體到底吃哪種值，連華氏換算裡的單位 bug 也原樣保留。用 Python 原型（`prototype/test_frame.py`）確認過，送出這個封包面板會亮，但這不代表 52 個欄位的位移都對。

不過拿 Windows 效能計數器和 `--dump-sensors` 的輸出逐欄比對，確實抓到兩個 bug：CPU 電壓抓錯感測器，讀數一直卡在 0.23 V 左右，主機板真正的 Vcore 是 1.3 V 上下；記憶體時脈則一直是 0。

## 測試硬體

**實機測試（2026-12-25）：** 較早的測試版（.NET 10、PawnIO 2.2.0）在下面這台電腦上跑了 60 秒，抓得到面板，讀到的記憶體用量和 Windows 顯示的一樣，CPU 使用率也差不多（2% 到 6%）。測完之後程式又改過，目前這一版還沒在實體電腦上跑過。其他實機測試結果都是用舊版（.NET 8、LibreHardwareMonitorLib 0.9.4）跑出來的。

完整驗證過的只有舊版，用的是這套配備：

- **面板：** JONSBO 機殼顯示面板，USB HID VID `0x5131` / PID `0x2007`
- **主機板：** ASUS TUF GAMING B650M-E WIFI
- **CPU／GPU：** AMD Ryzen 7 7700、AMD Radeon RX 9070 XT
- **作業系統：** Windows 11 build 26200

其他硬體都**沒測過**。不同主機板、不同 Super I/O 晶片的感測器名稱不一樣，而 `HardwareSensors.cs` 是靠名稱找感測器的。如果你的主機板不同，先跑 `JonsboMonitor.exe --dump-sensors`，再把 `BestOfSensor(...)` 裡的名稱改成你機器上的。

## 下載

到 [releases 頁面](https://github.com/Hydr0neFN/JonsPanel/releases)下載 `JonsPanel-<version>-win-x64.zip` 和 `SHA256SUMS.txt`。不用另外安裝 .NET。

用 PowerShell 驗證下載的檔案，雜湊值要和 `SHA256SUMS.txt` 裡的一樣。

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
- 程式沒有視窗。log 在 exe 旁邊的 `logs\jonsbo-monitor.log`。
- 安裝完要檢查環境，執行 `& "C:\Program Files\JonsPanel\JonsboMonitor.exe" --dump-sensors`，等幾秒，再打開 exe 旁邊的 `sensor-dump.txt`。開頭幾行是程式版本、PawnIO 狀態，以及是否用系統管理員權限執行。
- 測過：在[測試硬體](#測試硬體)那台電腦上，較早的測試版跑了 60 秒，舊版跑過更長的時間。GitHub Actions 另外會建置 zip，在沒有面板、沒裝 PawnIO 的 Windows runner 上啟動 exe，也會跑一遍排程工作的安裝和移除。
- 沒測過：目前這一版還沒在實體電腦上跑過，排程工作（SYSTEM 帳號）也沒在實體電腦上試過；其他硬體和 Windows 版本也都沒測。
- zip 裡附的是英文版 README，裡面的連結和圖片要到 [GitHub 頁面](https://github.com/Hydr0neFN/JonsPanel)才打得開。

### 登入時自動啟動

先關掉 JONSBO 原廠程式，不然兩個程式會搶同一塊面板。接著用系統管理員身分開 PowerShell，執行下面兩行。zip 如果不在「下載」資料夾，路徑要自己改。

```powershell
Expand-Archive "$HOME\Downloads\JonsPanel-0.1.0-win-x64.zip" "C:\Program Files\JonsPanel"
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Program Files\JonsPanel\install.ps1"
```

如果 `install.ps1` 說 `JONSBO_PC_Monitor` 工作還沒停用，就在最後一行指令後面加上 `-DisableVendorTask`。

要更新版本，先移除排程工作，把新版解壓縮蓋過舊版，再安裝一次：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Program Files\JonsPanel\uninstall.ps1"
Expand-Archive -Force "$HOME\Downloads\JonsPanel-<version>-win-x64.zip" "C:\Program Files\JonsPanel"
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Program Files\JonsPanel\install.ps1"
```

要移除程式，照上面的指令執行 `uninstall.ps1`，再刪掉資料夾。

排程工作會用 SYSTEM 帳號執行程式，所以程式如果放在一般帳號改得動的資料夾（例如「下載」，或另一顆硬碟上的一般資料夾），`install.ps1` 會拒絕安裝。資料夾是連結（junction、symlink）也不行。不要把檔案或舊資料夾搬進 `C:\Program Files`，原本的權限可能會跟著過去。請照上面的做法，直接解壓縮到那裡。

## PawnIO

要讀 CPU 溫度、功耗、時脈、電壓和主機板風扇轉速，得裝 [PawnIO](https://pawnio.eu) 驅動程式 2.0 以上版本。JonsPanel 不附這個驅動程式，也不會幫你裝。請到 <https://pawnio.eu> 下載，或執行：

```powershell
winget install namazso.PawnIO
```

裝好後登出再登入。程式只在啟動時檢查有沒有 PawnIO，重新登入時，排程工作就會再啟動一次程式。

沒裝 PawnIO，程式照樣能跑。CPU 負載、GPU 各項數值、記憶體用量和總量、記憶體時脈、日期和時間都正常；CPU 溫度、功耗、時脈、電壓、CPU 風扇和機殼風扇會顯示 0，程式啟動時也會在 log 寫明。以上是從原始碼和 Windows runner 的執行結果推斷的，還沒在實體電腦上試過。

## 建置與安裝

需要 .NET 10 SDK。

```powershell
cd src\JonsboMonitor
dotnet publish -c Release -r win-x64 --self-contained true
cd ..\..
```

接著用系統管理員身分開 PowerShell，`cd` 到 repo 的資料夾，執行：

```powershell
$dir = "C:\Program Files\JonsPanel"
New-Item -ItemType Directory -Force $dir
Copy-Item src\JonsboMonitor\bin\Release\net10.0-windows\win-x64\publish\JonsboMonitor.exe, install.ps1, uninstall.ps1 $dir
powershell -NoProfile -ExecutionPolicy Bypass -File "$dir\install.ps1"    # 要移除就跑 uninstall.ps1
```

`install.ps1` 會建立並啟動排程工作 `JonsboMonitorAlt`，每次登入時用 SYSTEM 帳號執行 exe（感測器函式庫需要系統管理員權限，部分數值還需要 PawnIO）。資料夾如果一般帳號改得動，指令碼會拒絕安裝。原廠的 `JONSBO_PC_Monitor` 工作還沒停用也一樣，因為兩邊會搶同一個裝置；加上 `-DisableVendorTask`，指令碼就會幫你停用。

exe 的參數：`--interval-ms=N`（重送間隔，預設 200 ms）、`--sensor-ms=N`（感測器更新間隔，預設 2000 ms；風扇轉速和 CPU 電壓最快 5000 ms 更新一次）、`--fahrenheit`（顯示華氏）。排程工作啟動 exe 時不帶參數。要加的話，打開「工作排程器」，編輯 `JonsboMonitorAlt` 的動作，把參數填進「新增引數」欄位，下次登入就會生效。再執行 `install.ps1` 會清掉這個設定。

log 在 exe 旁邊的 `logs/jonsbo-monitor.log`。其他細節請看[建置與安裝](docs/build.zh-TW.md)、[執行時的行為](docs/runtime.zh-TW.md)和[專案結構](docs/layout.zh-TW.md)。

## 限制與待辦

- **風扇對應還沒驗證。** 「CPU 風扇」和「機殼風扇」取的是 Super I/O 晶片上前兩個有在轉的風扇。CPU 風扇一停，機殼風扇的轉速就會跑到 CPU 風扇的位置。如果兩個顯示反了，把 `fanRpms[0]` 和 `fanRpms[1]` 對調。
- **裝了不只一張 GPU 的話**，顯示的是感測器函式庫列出的最後一張。順序是 AMD、NVIDIA、Intel，所以用 Intel CPU 的電腦可能會顯示內顯。
- **記憶體時脈**顯示的是資料速率（DDR5-6000 顯示 6000），跟工作管理員的標法一樣。
- **封包要一直重送**：面板不會保留上一個畫面，程式一停就變黑。間隔能不能比 200 ms 長，還沒測過。

細節見[已知問題](docs/known-issues.zh-TW.md)。

## 授權

本專案自己的程式碼採用 [Apache License 2.0](LICENSE) 授權。程式裡的第三方元件仍適用各自的授權條款，見 [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)。本專案是根據和 JONSBO 硬體通訊時觀察到的傳輸協定獨立重寫的，repo 裡沒有任何 JONSBO 原始碼。`PROTOCOL.md` 用文字說明觀察到的每個位元組代表什麼。`FrameBuilder.cs` 只追求*行為*一致，送出的位元組一模一樣，因為面板韌體只認完全正確的值。「JONSBO」只用來標示本專案相容的硬體。詳見 [LICENSE](LICENSE)。
