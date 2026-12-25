# 執行階段行為

[回到 README](../README.zh-TW.md)

- 靠 VID `0x5131` / PID `0x2007` 自動找面板 —— 沒有寫死的 COM 埠，插在哪個 USB
  hub/埠都沒差。
- 找不到裝置時（沒插，或是別款 JONSBO SKU），每 5 秒重試一次，每次都在 log 記一行。
  不會忙等。
- 沒裝 PawnIO 時，啟動時在 log 寫一行（缺哪些數值、怎麼安裝），然後照常執行。
  缺的數值顯示 0。裝好 PawnIO 後要重新啟動程式。
- 感測器數值預設每 2000ms 更新一次（原廠應用程式是 1000ms）；HID 訊框預設每
  200ms 重送一次（這點跟原廠一樣 —— `device_hid.js` 的 `getSendIntervalTime()`
  回傳常數 `200`）。
- `--interval-ms=N` / `--sensor-ms=N` / `--fahrenheit` 可以改預設值。**重送不能停：**面板不會保留上一個畫面，
  程式一停就變黑。間隔拉長到超過 200ms 行不行，還沒測。
- Log 寫到 exe 旁邊的 `logs/jonsbo-monitor.log`（超過 ~5MB 自動截斷），互動式
  執行時同步輸出到主控台。建置成 `WinExe`（不是 `Exe`），所以正常啟動（排程
  工作或雙擊）完全不會跳出主控台視窗 —— 不管哪種方式，log 檔才是準的。
- **單一執行個體保護：** 啟動時會取一個具名 mutex
  （`Global\JonsboMonitorAlt`）。如果已經有另一個真的在跑，新的那個會記下這件事
  然後結束（結束代碼 2），不會去搶同一個 USB 裝置。要跳過檢查請加
  `--allow-multiple`（只供測試）。下面的 `--dump-sensors` 和 `--bench-seconds`
  診斷旗標設計上不受這個保護限制 —— 它們只讀感測器，在開 HID 裝置之前就 return，
  也從不寫入面板，所以可以跟正式執行個體一起跑。
