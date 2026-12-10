# Farpoint 技術架構

> 對應規格：[SPEC.md](SPEC.md)。§4 的系統 API 已由任務卡 T1 實測（2026-12-04）。

## 1. 技術選型

| 項目 | 選擇 | 理由 |
|---|---|---|
| 語言 | Swift 6（strict concurrency） | 原生、記憶體安全 |
| 選單列 | AppKit `NSStatusItem` | 需要區分左右鍵、逐格播放圖示動畫；SwiftUI `MenuBarExtra` 做不到 |
| 設定視窗 | SwiftUI（由 `NSHostingController` 承載） | 表單簡單 |
| 建置 | Swift Package Manager ＋ `scripts/build-app.sh` | 不需要 Xcode 專案檔，CI 與本機一致 |
| 測試 | XCTest（`swift test`） | 不引入第三方測試框架 |
| 第三方依賴 | **無** | 降低供應鏈風險 |

## 2. 模組

```
Sources/
├── FarpointCore/        純邏輯，不 import AppKit，可完整單元測試
│   ├── ReminderEngine   狀態機：輸入事件 → 新狀態；輸出呈現資訊
│   ├── Settings         設定值與預設值、合法範圍
│   ├── SettingsStore    UserDefaults 讀寫（時間以整數分鐘儲存，讀取時校正到合法選項）
│   └── Pause            暫停結束時間（1 小時／到明天）
└── Farpoint/            App 殼層
    ├── AppDelegate      組裝各元件、App 生命週期
    ├── StatusItemController  圖示、點擊（選單內容由 AppDelegate 組成）
    ├── IconRenderer     以程式碼繪製各狀態圖示與動畫影格
    ├── ActivityMonitor  閒置秒數、鎖定／睡眠事件 → 送進 ReminderEngine
    ├── LoginItem        登入時自動啟動（SMAppService）
    ├── SettingsView     設定視窗（SwiftUI）；變更立即生效
    ├── KnowledgeView    「認識 20-20-20 法則」視窗內容（SwiftUI）
    ├── GuideView        使用說明視窗內容（SwiftUI）；第一次開啟時自動顯示
    ├── InfoWindowController  上面兩個唯讀視窗共用的視窗管理
    ├── InfoViews        上面兩個視窗共用的段落與條列元件
    ├── Strings          所有介面文字，經由 `L("key")` 取得在地化字串
    ├── DebugTools       Debug 版專用的自我檢查參數
    └── IconPreview      Debug 版專用：輸出所有樣式 × 狀態的對照圖
Support/Localization/
├── en.lproj/Localizable.strings
└── zh-Hant.lproj/Localizable.strings
Tests/
└── FarpointCoreTests/
```

原則：**所有「什麼時候該做什麼」的判斷都在 `FarpointCore`**；App 層只負責把系統事件送進去、把狀態畫出來。

## 3. 狀態機（ReminderEngine）

```swift
enum Phase {
    case working(activeSeconds: TimeInterval)
    case due(since: Date, lastNudgeAt: Date)
    case resting(endsAt: Date)
    case paused(until: Date)
}

enum ReminderEvent {
    case tick(now: Date, idleSeconds: TimeInterval)  // 約每秒一次
    case iconClicked(now: Date)
    case restNow(now: Date)
    case pause(until: Date)
    case resume
    case sessionInactive        // 鎖定、睡眠、螢幕關閉
    case sessionActive(now: Date)
    #if DEBUG
    case debugSetRemaining(now: Date, seconds: TimeInterval)
    case debugNudge(now: Date)
    #endif
}
```

- `ReminderEngine` 是純值型別：`handle(_:)` 處理事件、`presentation(at:)` 輸出圖示種類、狀態文字、點擊是否開始休息。
- **時間由事件帶入**（`now`），引擎本身不讀系統時鐘，所以測試可以任意快轉，不需要另外的 Clock 協定。
- 兩次 tick 的間隔若超過閒置門檻（例如睡眠時沒收到通知），視為已休息；時間倒退時不累積負數。
- 所有轉移規則對應 SPEC §3，每條規則至少一個單元測試。

## 4. 系統介接（App 層）

| 需求 | API | Sandbox／權限（T1 實測，macOS 27.2，ad-hoc 簽章） |
|---|---|---|
| 閒置秒數 | `CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)` | ✅ **可用**。沙盒內讀值與系統 `HIDIdleTime` 一致（2.43 s 對 2.42 s），有輸入時歸零；無權限請求 |
| 螢幕鎖定／解鎖 | `DistributedNotificationCenter`：`com.apple.screenIsLocked`／`com.apple.screenIsUnlocked` | ✅ **接收機制可用**：沙盒內可收到外部程序送出的 distributed notification。實際鎖定事件於 T6 實機驗證 |
| 鎖定狀態（輔助） | `CGSessionCopyCurrentDictionary()` 的 `CGSSessionScreenIsLocked` | ✅ 沙盒內可讀取 session 字典；未鎖定時此鍵不存在。可在 tick 時輪詢，作為漏接通知的保險 |
| 睡眠／喚醒 | `NSWorkspace.willSleepNotification`／`didWakeNotification` | ✅ 可註冊、不需權限。實際觸發於 T6 實機驗證 |
| 螢幕關閉／開啟 | `NSWorkspace.screensDidSleepNotification`／`screensDidWakeNotification` | ✅ 同上 |
| 減少動態效果 | `NSWorkspace.shared.accessibilityDisplayShouldReduceMotion` ＋ 變更通知 | ✅ 可讀取 |
| 登入時啟動 | `SMAppService.mainApp` | ⚠️ 從建置資料夾執行時 `status` 為 `notFound`。T8 已實作：`register()` 失敗時，設定視窗顯示說明與「打開登入項目設定」按鈕（`SMAppService.openSystemSettingsLoginItems()`），引導使用者手動加入；`requiresApproval` 時同樣提示。開發過程不在開發者電腦上呼叫 `register()`，實際效果由使用者在 `/Applications` 登出再登入驗證 |
| 設定儲存 | `UserDefaults.standard`（沙盒容器內） | ✅ 沙盒容器 `~/Library/Containers/io.github.kimjcode.farpoint` 已確認 |

閒置偵測在 Sandbox 內可用，SPEC §3.1 維持原設計，不需要退回方案。

## 4.1 在地化

- 介面文字一律透過 `Strings`／`L("key")` 取得，`Support/Localization/<語言>.lproj/Localizable.strings` 提供 `en` 與 `zh-Hant`（台灣用語）。介面跟隨系統語言。
- 不用 SwiftPM 資源（`Bundle.module`）：它會在 `.app` 根目錄產生資源 bundle，破壞程式碼簽章。改由 `build-app.sh` 把 `.lproj` 複製到 `Contents/Resources`，`Info.plist` 以 `CFBundleLocalizations` 宣告語言。
- 不用 String Catalog（`.xcstrings`）：它需要 Xcode 編譯，本專案只用 SwiftPM 與命令列工具。
- `build-app.sh` 建置前檢查：每個 `.strings` 檔語法正確、語言正好是 en 與 zh-Hant、程式碼用到的 key 每種語言都有、沒有多餘的 key、各語言的格式符號（`%d`、`%@`）一致。任何一項不符就建置失敗。

## 5. 計時與耗電

- 計時用 1 秒 `Timer`，設定 `tolerance`，讓系統合併喚醒。
- 動畫只在需要時（時間到的眨眼、看遠中、計時中每次自然眨眼的前後約 2 秒）以每秒 12 格換影格，其餘時間不重繪。
- 睡眠期間不計時；喚醒後以實際時間差修正，不依賴 timer 累加。

## 6. 資安設計

| 層面 | 做法 |
|---|---|
| 權限 | Entitlements 只有 `com.apple.security.app-sandbox`；`build-app.sh` 以白名單強制檢查 |
| 執行期 | Hardened Runtime；建置時驗證簽章與 entitlements 一致 |
| 網路 | 無網路 entitlement，沙盒層級禁止連線 |
| 資料 | 只存設定值；不記錄輸入內容、不記錄使用歷史 |
| 依賴 | 無第三方套件；CI 只允許 GitHub 官方 action，且固定 commit SHA |
| 供應鏈 | Dependabot 追蹤 action 更新；push protection 阻擋機密 |
| 發行 | 見 T11：SHA-256 校驗碼＋建置來源證明（build provenance attestation） |

閒置偵測只讀取「距離上次輸入幾秒」這個數字，**不讀取任何輸入內容**，也不需要輸入監控權限。

## 7. 測試策略

| 層級 | 內容 | 執行 |
|---|---|---|
| 單元測試 | `FarpointCore` 狀態機、設定範圍；用假時鐘模擬 20 分鐘、閒置、睡眠 | `swift test`，CI 每次執行 |
| 建置驗證 | 權限白名單、簽章、Hardened Runtime；正式版須為通用二進位檔（Apple 晶片＋Intel） | `scripts/build-app.sh`，CI 每次執行 |
| 發行 | 推送版本 tag：測試 → 建置 → zip → SHA-256 → 建置來源證明 → GitHub Release | `.github/workflows/release.yml` |
| 手動驗收 | 圖示觀感、動畫、左右鍵、鎖定／睡眠、減少動態效果、深淺色、VoiceOver | 發版前依 [TASKS.md](TASKS.md) T10 清單 |

### Debug mode

`scripts/build-app.sh --debug` 建出 `build/debug/Farpoint.app`，選單多一個「🛠 Debug」區塊：

| 項目 | 作用 |
|---|---|
| 跳到「時間到」／只剩 10 秒 | 送出 `debugSetRemaining`，不必真的等 20 分鐘 |
| 立刻再提醒 | 送出 `debugNudge`，馬上再張望一次（「時間到的提醒」設為每 N 分鐘或只提醒一次時才看得出來） |
| 時間加速 | 工作間隔 20 秒；「時間到的提醒」設為每 N 分鐘時改成每 30 秒；每次張望 20 秒（一輪）；閒置門檻不變 |
| 計時中眨眼加速 | 計時中的自然眨眼改成約每 3 秒一次（平常依設定約 15 或 45 秒），方便觀察眨眼的樣子 |
| 隨機一定出隱藏款 | 「隨機」每次換款都換成隱藏款（平常約 1/30），方便驗看。圖示樣式選單最下方另列出隱藏款（只有 Debug 版），可直接切換 |
| 預覽圖示狀態 | 不必等，直接切換成計時中、提醒中（張望）、等待中、看遠中、暫停中的樣子（圖示樣式在一般選單的「圖示樣式」切換） |
| 重新倒數紀錄 | 最近 30 次「自動歸零」的時間與原因：閒置多久、計時中斷多久（睡眠或計時被延遲）、鎖定／睡眠／螢幕關閉，以及當時已累積多少。看遠結束、恢復暫停不算。也寫進系統紀錄，App 重開後仍查得到：`log show --predicate 'subsystem == "io.github.kimjcode.farpoint"' --info --last 1d` |

Debug 版另有幾個不需點選的參數（輸出檔存在 App 沙盒的暫存資料夾）：

| 參數 | 作用 |
|---|---|
| `--export-icons` | 把所有風格 × 狀態輸出成一張對照圖 |
| `--export-gif [樣式]` | 輸出 README 用的動畫：計時 → 時間到張望 → 點一下 → 看遠 → 回到計時；可指定樣式，例如 `catFace`（`docs/images/flow-*.gif`） |
| `--export-states` | 輸出 README 用的圖：預設眼睛四種狀態在淺色／深色選單列（`docs/images/menu-bar-states.png`） |
| `--dump-strings` | 印出所有介面文字 |
| `--export-settings` | 把設定視窗輸出成 PNG |
| `--export-card` | 把「認識 20-20-20 法則」視窗輸出成 PNG |
| `--export-guide` | 把使用說明視窗輸出成 PNG |

加上 `-AppleLanguages '(en)'` 或 `'(zh-Hant)'` 可指定語言，例如：

```bash
build/debug/Farpoint.app/Contents/MacOS/Farpoint --dump-strings -AppleLanguages '(zh-Hant)'
```

所有 debug 程式碼都包在 `#if DEBUG` 內，**正式版完全不含**；可對正式版執行 `strings build/Farpoint.app/Contents/MacOS/Farpoint | grep Debug` 確認。
