# 資源用量

[回到 README](../README.zh-TW.md)

這裡的數字都是舊版（.NET 8、LibreHardwareMonitorLib 0.9.4）量的。目前這一版還沒量過。

**原廠（JONSBO PC Monitor，Electron）：** 實測結果：開機 34.4 小時累積 3,966 秒 CPU 時間，等於持續佔用**單一核心的 3.20%**。這些用量分散在 Electron 主行程、4 個子行程和 `SystemInfos.exe`。

**JonsPanel：** 在程式實際驅動面板時量的。量測指令：

```powershell
Get-Process JonsboMonitor | Select-Object WorkingSet64, PrivateMemorySize64, CPU
```

原本的設計目標是 working set 低於 30MB、持續佔用單一核心低於 0.3%。從下面的穩態數字看，private working set 很接近目標，但 total working set（獨立式 .NET runtime 本身就要佔掉一部分）和 CPU 都比目標高，原因後面逐項說明。

**量測全程，這台電腦都在忙別的工作，CPU 負載 70-90%**（用 `\Processor Information(_Total)\% Processor Utility` 確認過），所以這些數字偏保守。電腦閒置時，數字只會持平或更好。

- **CPU，穩態：** **約單一核心的 0.7%**，最佳化前是 **1.263%**。改了三個地方：原本每次輪詢都用 LINQ 找感測器，改成快取 `ISensor` 參照；`Update()` 只更新實際會讀的硬體節點；WMI 的記憶體時脈查一次就快取，不再每次輪詢都重查。另外還把更新頻率分成快慢兩種（主機板/Super I/O 的風扇和 Vcore 每 5 秒，CPU/GPU/記憶體維持預設的 2 秒），但這一項能省多少 CPU，還沒單獨跑過 benchmark。
- **Working set，穩態：** 長時間 soak 測試（程式放著不動，每 60 秒取樣一次）裡，working set 一開始約 56MB，大約 9 分鐘後爬到頂，之後一路持平在 **total working set 約 65MB / private working set 約 29.5MB**，沒有再長。可見只是啟動時往上爬一次就穩住了，沒有記憶體洩漏。要對照 <30MB 的目標，該看的是 **private working set**：這個數字不會被獨立式 .NET runtime 的共用分頁墊高，拿來跟原廠程式比也比較公平。total working set 則包含那些共用分頁，單檔獨立式發行的話，程式本身再怎麼瘦身，也有個壓不下去的下限。舊的 .NET 8 版也做過 framework-dependent 組建（用機器上已裝的 8.0.29 runtime，不打包）。如果你寧可安裝麻煩一點，也要壓低 total working set，可以考慮這個做法；不過還沒換上去實測比較。
- **原廠（JONSBO PC Monitor，Electron），供參考：** 持續佔用單一核心 3.20%（見上文）。working set 沒有量，因為原廠程式拆成 5 個以上的行程，硬湊一個數字來比沒什麼意義。
