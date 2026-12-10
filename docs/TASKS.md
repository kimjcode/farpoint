# Farpoint v0.1 任務卡

> 依據：[SPEC.md](SPEC.md)、[ARCHITECTURE.md](ARCHITECTURE.md)
> 狀態欄對應 GitHub issue 是否已關閉；各任務卡內的勾選框只勾已實際確認的項目。
> 進度追蹤：[GitHub Issues（v0.1 milestone）](https://github.com/kimjcode/farpoint/milestone/1)
> 大小：S ≈ 半天內、M ≈ 1 天、L ≈ 2 天以上

## 依賴關係

```
T1 技術驗證 ─────────────────────┐
T2 專案結構 ──► T3 狀態機 ───────┼──► T5 選單列整合 ──► T7 選單 ──► T8 設定 ──► T9 在地化 ──► T10 驗收 ──► T11 發行
T4 圖示原型（可與 T1–T3 並行）──┘         ▲
                                 T6 活動偵測（需 T1、T3）
```

| ID | Issue | 任務 | 大小 | 依賴 | 狀態 |
|---|---|---|---|---|---|
| T1 | [#1](https://github.com/kimjcode/farpoint/issues/1) | 技術驗證：Sandbox 內的系統 API | S | — | ✅ 完成 |
| T2 | [#2](https://github.com/kimjcode/farpoint/issues/2) | 專案結構：拆出 Core 與測試 | S | — | ✅ 完成 |
| T3 | [#3](https://github.com/kimjcode/farpoint/issues/3) | 核心狀態機 ReminderEngine | M | T2 | ✅ 完成 |
| T4 | [#4](https://github.com/kimjcode/farpoint/issues/4) | 圖示與動畫原型 | M | — | ✅ 完成 |
| T5 | [#5](https://github.com/kimjcode/farpoint/issues/5) | 選單列整合（NSStatusItem） | M | T3、T4 | ✅ 完成 |
| T6 | [#6](https://github.com/kimjcode/farpoint/issues/6) | 活動偵測接線 | S | T1、T3 | ✅ 完成 |
| T7 | [#7](https://github.com/kimjcode/farpoint/issues/7) | 選單 | S | T5 | ✅ 完成 |
| T8 | [#8](https://github.com/kimjcode/farpoint/issues/8) | 設定視窗與登入啟動 | M | T7 | ✅ 完成 |
| T9 | [#9](https://github.com/kimjcode/farpoint/issues/9) | 在地化（English／繁體中文） | S | T8 | ✅ 完成 |
| T10 | [#10](https://github.com/kimjcode/farpoint/issues/10) | 手動驗收與文件同步 | S | T1–T9 | ✅ 完成 |
| T11 | [#11](https://github.com/kimjcode/farpoint/issues/11) | 發行流程 | M | T10 | ✅ 完成（v0.1.0，2026-12-10） |
| T12 | [#12](https://github.com/kimjcode/farpoint/issues/12) | 認識 20-20-20 法則視窗（SPEC §5.2） | S | T9 | ✅ 完成 |
| T13 | [#13](https://github.com/kimjcode/farpoint/issues/13) | 使用說明視窗（SPEC §5.3） | S | T12 | ✅ 完成 |

---

## T1　技術驗證：Sandbox 內的系統 API

**目標**：確認架構依賴的系統 API 在「App Sandbox＋Hardened Runtime＋ad-hoc 簽章」下可用，而且不會跳出任何權限請求。

**內容**
- 在暫時的驗證分支加入最小程式碼，實際以 `scripts/build-app.sh` 建置後測試：
  1. `CGEventSource.secondsSinceLastEventType` 取得閒置秒數。
  2. `com.apple.screenIsLocked`／`screenIsUnlocked` 通知。
  3. `NSWorkspace` 睡眠／喚醒、螢幕關閉／開啟通知。
  4. `SMAppService.mainApp.register()` 在 ad-hoc 簽章下的行為。
- 結果寫回 ARCHITECTURE.md §4，把「待驗證」改成實測結論。

**驗收標準**
- [x] 四項 API 各有實測結論（可用／不可用／有條件可用）。
- [x] 確認全程**沒有任何權限對話框**，「系統設定 → 隱私權與安全性」中沒有出現 Farpoint。
- [x] 若閒置偵測不可用：SPEC §3.1 改為退回方案，並告知產品負責人。（不適用：實測可用）
- [x] 驗證用程式碼不併入 `main`。

---

## T2　專案結構：拆出 Core 與測試

**目標**：建立可單元測試的結構，CI 開始跑測試。

**內容**
- `Package.swift` 新增 `FarpointCore` library target 與 `FarpointCoreTests` test target。
- `Farpoint` executable 依賴 `FarpointCore`。
- CI 在 `scripts/build-app.sh` 之前加 `swift test`。

**驗收標準**
- [x] `swift test` 在本機與 CI 皆通過（至少一個佔位測試）。
- [x] `scripts/build-app.sh` 仍通過所有資安檢查。
- [x] 仍然沒有任何第三方依賴（`Package.swift` 無 `dependencies`）。

---

## T3　核心狀態機 ReminderEngine

**目標**：在 `FarpointCore` 實作 SPEC §3 的完整狀態與規則，100% 以測試驅動。

**內容**
- `Phase`、`ReminderEvent`、`Settings`（見 ARCHITECTURE §3）。時間由事件帶入，不需要 Clock 協定。
- 轉移函式輸出新狀態，以及呈現資訊：目前是否在眨眼、剩餘分鐘數、狀態文字種類。

**驗收標準**（每條至少一個測試，使用假時鐘）
- [x] 使用中累積 20 分鐘 → 時間到。
- [x] 閒置未滿門檻 → 照常累積；閒置達門檻 → 歸零。
- [x] 時間到後閒置達門檻 → 回到計時中（歸零）。
- [x] 鎖定／睡眠 → 歸零，期間不累積；解鎖／喚醒後從 0 開始。
- [x] 時間到 → 預設一直張望到點擊；設為每 N 分鐘時，前 60 秒張望、之後靜態，每隔 N 分鐘再張望 60 秒。
- [x] 時間到的提醒＝只提醒一次 → 只在時間到時張望 60 秒。
- [x] 時間到時點圖示 → 看遠 20 秒；20 秒後自動回到計時中（歸零）。
- [x] 非時間到狀態點圖示 → 狀態不變（由 App 層打開選單）。
- [x] 立即休息 → 看遠 20 秒。
- [x] 暫停 1 小時／到明天（隔天 00:00）→ 時間到或恢復後從 0 開始。
- [x] 設定值超出 SPEC §6 範圍時會被夾回合法值。
- [x] 系統時間大幅跳動（例如睡眠很久後喚醒）不會造成負數或立即誤觸發。

---

## T4　圖示與動畫原型

**目標**：做出四種狀態的圖示與動畫，讓產品負責人**實際看過**再定稿。

**內容**
- `IconRenderer` 以程式碼繪製（不使用外部美術檔）：
  - 計時中：張開的眼睛（template image）。
  - 時間到：左右張望、不時慢慢眨一下的動畫（2026-12-09 由慢慢眨眼改為張望）＋ 帶柔和顏色的靜態眼睛。
  - 看遠 20 秒：「望向遠方」動畫（眼睛輪流看右上、左上，看的那一側出現小星星）。
  - 暫停中：閉眼睡覺。
- 選單「圖示樣式」與 Debug 選單「預覽圖示狀態」可即時切換；`Farpoint --export-icons`（Debug 版）輸出所有風格與狀態的對照圖。
- 提供候選風格。定案的 12 款見 [SPEC §4.1](SPEC.md#41-圖示樣式t4已定案)。
- 選單「圖示樣式」讓使用者自選（每款附預覽圖），選擇存在 UserDefaults，重開 App 仍保留。也可選「隨機」：每次看遠結束換成另一款，約 1/30 的機會換成隱藏款（SPEC §4.2）。

**驗收標準**
- [x] 四種狀態在淺色／深色選單列下都清楚可辨。
- [x] 不靠顏色也能分辨狀態（形狀不同）。
- [x] 動畫只改變形狀、不閃爍：時間到以 20 秒為一輪，慢慢眨一下（約 0.75 秒）後左右張望兩次。
- [x] 「減少動態效果」開啟時，有對應的靜態版本。
- [x] 圖示樣式可由使用者在選單中切換並記住選擇。
- [x] **產品負責人決定正式保留哪幾款與預設款**（2026-12-07：12 款＋2 款隱藏款，預設 1 號）。
- [x] 每款在「時間到」都有形狀上的差異，不只靠顏色（SPEC §7）。

---

## T5　選單列整合（NSStatusItem）

**目標**：用 AppKit `NSStatusItem` 取代目前的 SwiftUI `MenuBarExtra`，把狀態機和圖示接起來。

**內容**
- `AppDelegate` 組裝 `ReminderEngine`、`IconRenderer`、`StatusItemController`。
- 1 秒 tick（含 `tolerance`）驅動狀態機；只在動畫期間高頻換影格。
- 點擊：時間到時左鍵 → 開始休息；其他狀態左鍵 → 選單；右鍵／Control＋點擊 → 選單。
- 監聽「減少動態效果」設定變更。
- VoiceOver 標籤隨狀態更新。
- Debug mode（只在 `scripts/build-app.sh --debug` 建置中存在，以 `#if DEBUG` 排除於正式版）：選單多一個「🛠 Debug」區塊，可跳到「時間到」、只剩 10 秒、立刻再提醒、時間加速（20 分 → 20 秒、再提醒 10 秒）、計時中眨眼加速（約每 3 秒）、隨機一定出隱藏款、預覽各圖示狀態、查看重新倒數紀錄（自動歸零的時間與原因）。

**驗收標準**
- [x] 縮短時間模式下，完整走過「計時 → 時間到 → 點擊 → 看遠 → 自動回到計時」。
- [x] 左右鍵行為符合 SPEC §5。
- [x] 閒置時（沒有動畫）CPU 使用率接近 0%（活動監視器觀察）。
- [x] VoiceOver 唸出的內容與狀態一致。

---

## T6　活動偵測接線

**目標**：把 T1 驗證過的系統事件接進狀態機。

**內容**
- `ActivityMonitor`：每次 tick 提供閒置秒數；鎖定／睡眠／螢幕關閉 → `sessionInactive`；解鎖／喚醒 → `sessionActive`。

**驗收標準**
- [x] 實機測試：離開達閒置門檻後回來，計時已歸零。
- [x] 實機測試：鎖定螢幕再解鎖，計時已歸零。
- [x] 實機測試：闔上筆電螢幕讓它睡眠再打開，計時已歸零且沒有誤觸發「時間到」。
- [x] 沒有新增任何 entitlement 或權限請求。

---

## T7　選單

**目標**：實作 SPEC §5.1 的選單。

**內容**
- 狀態文字（四種，見 SPEC §5.1）。
- 立即休息、暫停 ▸ 1 小時／到明天、恢復、圖示樣式 ▸、使用說明…、認識 20-20-20 法則…、設定…、結束 Farpoint。

**驗收標準**
- [x] 每個項目都能正確觸發對應的狀態轉移。
- [x] 暫停中顯示「恢復」與恢復時間（HH:mm）。
- [x] 剩餘分鐘數每次打開選單都是最新的。

---

## T8　設定視窗與登入啟動

**目標**：實作 SPEC §6 的設定。

**內容**
- SwiftUI 設定視窗：工作間隔、時間到的提醒、閒置門檻、計時中眨眼、登入時自動啟動。
- `SettingsStore`：UserDefaults 讀寫，變更即時生效。
- `LoginItem`：依 T1 結論使用 `SMAppService`。

**驗收標準**
- [x] 改設定後不需重開 App 即生效（設定視窗直接更新 `ReminderEngine.settings`；待 T10 實機操作確認）。
- [x] 重開 App 後設定仍保留（`SettingsStore` 單元測試；啟動時讀取）。
- [x] 登入時自動啟動實測有效（登出再登入）：2026-12-10 於 `/Applications` 實測通過（ACCEPTANCE B-19）；失敗時設定視窗會引導手動加入。
- [x] 設定值只出現在 App 的沙盒容器內（`~/Library/Containers/io.github.kimjcode.farpoint`）。

---

## T9　在地化（English／繁體中文）

**目標**：介面跟隨系統語言。

**內容**
- 所有使用者看得到的文字改用 `Localizable.strings`（不用 String Catalog 的理由見 ARCHITECTURE §4.1）。
- 提供 `en` 與 `zh-Hant`。

**驗收標準**
- [x] 系統語言切換為英文或繁體中文時，選單、設定、VoiceOver 標籤都正確顯示（以 `--dump-strings`、`--export-settings` 指定語言確認；實際切換系統語言於 T10 再看一次）。
- [x] 沒有寫死在程式碼裡的介面文字（Debug 選單除外，正式版不含）。建置時自動檢查 key 是否齊全。
- [x] 繁中用詞為台灣用語。

---

## T10　手動驗收與文件同步

**目標**：發版前完整驗收，並讓文件與實作一致。逐項步驟見 [ACCEPTANCE.md](ACCEPTANCE.md)。

**驗收清單**
- [x] SPEC §3–§7 每一條都實際操作過（2026-12-10，ACCEPTANCE B 1–24 全部通過）。
- [x] 淺色／深色、減少動態效果、VoiceOver、英文／繁中。
- [x] 多螢幕、全螢幕 App（確認已知限制如 README 所述）。
- [x] `codesign --display --entitlements -` 只列出 `app-sandbox`（2026-12-07）。
- [x] 「隱私權與安全性」中沒有 Farpoint 的任何權限紀錄。
- [x] SPEC、ARCHITECTURE、SECURITY 與實作一致；README 的「Status」更新（2026-12-10）。
- [x] README 截圖：「How it works」加上預設眼睛四種狀態在淺色／深色選單列的圖（`docs/images/menu-bar-states.png`，Debug 版 `--export-states` 由實際繪圖程式匯出；2026-12-10）。

---

## T11　發行流程

**目標**：讓使用者能安全地下載並驗證 Farpoint。

**內容**
- GitHub Actions 在推送版本 tag（`v*`）時：建置 → 打包 zip → 產生 SHA-256 校驗碼 → 產生建置來源證明（`actions/attest-build-provenance`，GitHub 官方 action，固定 SHA）→ 建立 GitHub Release。
- Release workflow 只給必要權限（`contents: write`、`id-token: write`、`attestations: write`）。
- README 加入「如何驗證下載檔」（`shasum -a 256`、`gh attestation verify`）。
- 正式版建置為通用二進位檔（Apple 晶片＋Intel，2026-12-10），Debug 版只建本機架構。
- 實作：[.github/workflows/release.yml](../.github/workflows/release.yml)。tag 版本須與 `Info.plist` 的版本一致；含 `-` 的 tag（如 `v0.1.0-test.1`）發成 pre-release。

**決定（2026-12-04）：不加入 Apple Developer Program**
- 發行檔維持 ad-hoc 簽章，不做 Developer ID 簽章與 Apple 公證。
- 使用者第一次開啟會看到 Gatekeeper 警告。README 說明安全的開啟方式：先用校驗碼與 `gh attestation verify` 確認檔案未被竄改，再到「系統設定 → 隱私權與安全性」按「強制打開」。
- **不教使用者關閉 Gatekeeper、不教 `xattr` 移除隔離標記。**
- 補償措施：SHA-256 校驗碼＋建置來源證明，讓下載者能驗證檔案確實由本 repo 的 CI 建出。

**驗收標準**
- [x] 推送測試 tag 後自動產生 Release，內含 zip 與校驗碼（2026-12-10，`v0.1.0-test.1`）。
- [x] `gh attestation verify` 對下載檔驗證成功（SLSA provenance v1，來源為 `release.yml`、commit `b0ddd26`、GitHub 代管的 runner）。
- [x] 下載的 App 實測可依 README 說明開啟（2026-12-10，`v0.1.0-test.1`：未打開 →「完成」→ 隱私權與安全性「強制打開」→ 再按「強制打開」，眼睛正常出現；README 已照實際畫面改寫）。

---

## Backlog（v0.1 之後）

- 貓咪主題的提醒動畫（僅限「時間到」那一刻）。
- 休息時加「慢慢完整眨眼 5 次」提示。
