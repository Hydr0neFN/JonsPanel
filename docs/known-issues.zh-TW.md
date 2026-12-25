# 已知問題與待驗證事項

[回到 README](../README.zh-TW.md)

**實機測試（2026-12-25）：** 較早的測試版（.NET 10、PawnIO 2.2.0）在 [README](../README.zh-TW.md#測試硬體) 列的電腦上跑了 60 秒，抓得到面板，讀到的記憶體用量和 Windows 顯示的一樣，CPU 使用率也差不多（2% 到 6%）。測完之後程式又改過，目前這一版還沒在實體電腦上跑過。其他實機測試結果都是用舊版（.NET 8、LibreHardwareMonitorLib 0.9.4）跑出來的。

- **log 裡的數值：** `clock=` 是跑最快那顆核心的時脈，所以會比 Windows 顯示的高。`vid=` 顯示的其實是主機板的 Vcore，跟 CPU 自己回報的 VID 不一樣。
- **沒裝 PawnIO：** CPU 溫度、功耗、時脈、電壓和兩個風扇都顯示 0。這時 LibreHardwareMonitorLib 還是會列出部分 CPU 感測器，但數值是錯的（0，或 VID 顯示 1.55 V），程式會略過這些數值。以上是從原始碼和 Windows runner 的執行結果推斷的，還沒在實體電腦上試過。
- `HardwareSensors.cs` 只用經驗法則分辨 CPU 風扇和機殼風扇：取 Super I/O 晶片上前兩個有在轉的風扇。晶片給的標示不可靠，看不出哪個對應哪個實體插座。如果在這張主機板上順序相反，就在 `HardwareSensors.Read()` 裡把兩個索引對調（搜尋 `fanRpms[0]` / `fanRpms[1]`），或用 `JonsboMonitor.exe --dump-sensors`（見下文）列出實際的感測器名稱，再照名稱寫死。
- GPU 感測器的名稱因廠商和驅動程式而異。`BestOfSensor()` 會試幾個常見的子字串（"gpu core"、"d3d 3d" 等），都找不到就用列出來的第一個，不會直接失敗。
- **CPU VID，已修：** 在這張主機板上，CPU 硬體節點底下各核心的 `"Core #N VID"` 感測器讀到的並*不是*真正的電壓：不管負載多少，都固定在 ~0.22-0.24V（用 `--dump-sensors` 確認過）。真正的 Vcore（負載下 1.2-1.3V，在 Ryzen 7 7700 的正常範圍內）要看 Nuvoton Super I/O 晶片，位置在 `Motherboard/SubHardware` 底下，名稱是 `"Vcore"`。`HardwareSensors.Read()` 現在優先讀這個 `Vcore`，主機板完全沒有 Super I/O Vcore 讀數時，才改讀 CPU 節點的 VID 感測器（數值八成還是錯的）。
- **記憶體時脈，已修：** 不是每張主機板的 Super I/O 都會透過 LHM 提供記憶體時脈感測器（這張就沒有）。讀不到時改用 WMI 的 `Win32_PhysicalMemory.ConfiguredClockSpeed`，讀到的是 DDR 資料速率 MT/s（這組 DDR5-6000 EXPO 是 6000）；真正的時脈只有一半（3000MHz，因為 DDR 是雙倍資料速率）。這裡刻意顯示 MT/s：Windows 工作管理員和多數消費級監控工具幫 DDR 記憶體標的「MHz」就是這個數字，拿其他工具對照才會一致。`FrameBuilder.cs` 照抄華氏 `TempEnd` 的怪癖，也是基於同樣的考量。如果在某張主機板上還是讀到 0，代表 WMI 本身就沒回報任何一條記憶體的設定時脈。
- `JonsboMonitor.exe --dump-sensors` 會把 LHM 看得到的每個感測器（硬體 / 名稱 / 類型 / 數值）寫進 exe 旁邊的 `sensor-dump.txt`，然後結束。上面真正的 Vcore 和記憶體時脈感測器名稱就是這樣找出來的。換了主機板，覺得哪個欄位怪怪的，就跑一次，`grep` 你要找的欄位，再把 `HardwareSensors.cs` 裡對應的 `BestOfSensor(...)` 改成實際的感測器名稱。
