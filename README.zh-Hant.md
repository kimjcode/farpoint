# Farpoint

[English](README.md) | 繁體中文

**不會打斷你的 20-20-20 護眼提醒。**

每看螢幕 20 分鐘，就看向 6 公尺外的遠方 20 秒。
Farpoint 用選單列上的一隻小眼睛，幫你養成這個習慣：
不跳視窗、不出聲、不要任何權限。

<p align="center">
  <img src="docs/images/flow-lashes.gif" width="340" alt="眼睛計時中，時間到變橘色左右張望，點一下後變藍綠色望向遠方">
  <img src="docs/images/flow-cat.gif" width="340" alt="同樣的流程，換成貓臉樣式">
</p>
<p align="center"><sub>計時 → 時間到，左右張望 → 點一下 → 看遠。共 12 種眼睛可以換，也可以選隨機。</sub></p>

> 在視光學裡，「遠點」（*far point*）是眼睛的調節肌完全放鬆時，能看清楚的最遠距離。
> 健康的眼睛，遠點幾乎在無限遠：大約 6 公尺以外就算。Farpoint 就是要把你的視線送到那裡。

## 為什麼選 Farpoint

大多數休息提醒會被刪掉，原因都一樣：它在開會、簡報或專心想事情的時候跳出來。
Farpoint 剛好相反。

- **不打斷你**：不跳全螢幕休息、不把畫面變暗、不發通知、不出聲。
  因為它從不搶走你的畫面，也就不需要偵測麥克風或相機來猜你是不是在開會。
- **等你有空**：時間到了，眼睛會等你方便時再點它。通知幾秒就消失了，Farpoint 不會。
  如果你在忙，它會一直張望找你，而且不會越來越吵。
- **圖示就是示範**：計時中，眼睛會不時自然眨眼，提醒你也眨眨眼，因為盯著螢幕時，人眨眼的次數會少很多。
  休息時它望向遠方，你也跟著看遠。
- **零權限，而且你可以自己驗證**：唯一的 entitlement 是 App Sandbox，
  只要多加任何一項，建置就會失敗。詳見[隱私與安全](#隱私與安全)。
- **小巧、原生**：以 Swift 撰寫，沒有第三方依賴，App 不到 1 MB。

如果你想要的是「強制停下來休息」，Farpoint 不適合你；
[Stretchly](https://github.com/hovancik/stretchly) 和
[BreakTimer](https://github.com/tom-james-watson/breaktimer-app) 在這方面做得很好。

## 怎麼運作

一切都在選單列的一隻小眼睛上。

![眼睛在淺色與深色選單列上的樣子：計時中、時間到（橘色）、看遠（藍綠色加星星）、暫停](docs/images/menu-bar-states.png)

| 眼睛… | 代表 |
|---|---|
| 張開，不時自然眨眼 | 正在計算你的螢幕時間。 |
| 變成橘色，左右張望，不時慢慢眨一下 | 20 分鐘到了，點一下眼睛。 |
| 變成藍綠色並望向遠方，一顆小星星跟著視線 | 看向 6 公尺外的地方 20 秒。時間到會自動恢復。 |
| 睡著 | 已暫停。 |

- 只計算真正看螢幕的時間。離開 5 分鐘、鎖定螢幕或讓電腦睡眠，都會重新計時。
- 工作間隔、時間到的提醒方式（一直張望，或每隔一段時間才提醒）、離開多久算休息，以及計時中眼睛多久眨一次，都可以在設定調整。另有實驗功能「時間到時先閃一下」，預設關閉。
- 在選單的「圖示樣式」挑你喜歡的眼睛，每種樣式都有預覽；也可以選「隨機」，每次休息完就換一款。隨機裡還藏了幾款選單裡沒有的眼睛。
- 選單裡的「使用說明…」會解釋眼睛的各種狀態和該怎麼做，第一次開啟時也會自動顯示一次。
- 「認識 20-20-20 法則…」說明這個法則為什麼有幫助，並附上資料來源。
- 可以設定登入時自動啟動。
- 支援英文與繁體中文，跟隨系統語言。

> 狀態：v0.1.0 已發行，請到 [Releases](https://github.com/kimjcode/farpoint/releases/latest) 下載（見[安裝](#安裝)）。
> 完整規格見 [docs/SPEC.md](docs/SPEC.md)。

## 安裝

需要 macOS 14 以上，Apple 晶片或 Intel 都可以。

1. 從[最新版本](https://github.com/kimjcode/farpoint/releases/latest)下載
   `Farpoint-x.y.z.zip` 和 `Farpoint-x.y.z.zip.sha256`。
2. 檢查下載檔。打開「終端機」，切到存放這兩個檔案的資料夾（通常是 `cd ~/Downloads`），執行：

   ```bash
   shasum -a 256 -c Farpoint-*.zip.sha256
   gh attestation verify Farpoint-*.zip --repo kimjcode/farpoint
   ```

   如果資料夾裡有不只一個版本的 Farpoint，請改打完整檔名。

   第一行應該顯示 `OK`，代表檔案完整、沒有損壞。第二行需要先安裝
   [GitHub CLI](https://cli.github.com)，它會證明這個 zip 是由本 repo 的 GitHub Actions
   從公開原始碼建出來的，不是有人手動上傳的，應該顯示 `✓ Verification succeeded!`。這是比較可靠的檢查。
3. 解壓縮，把 `Farpoint.app` 拖到「應用程式」資料夾。
4. 打開 Farpoint。第一次開啟時，macOS 會顯示「未打開『Farpoint.app』」，說 Apple 無法驗證它是否為惡意軟體，
   因為 Farpoint 沒有經過 Apple 公證。按「完成」（不要按「丟到垃圾桶」），再打開「系統設定 → 隱私權與安全性」，往下捲到「已阻擋『Farpoint.app』以保護你的 Mac。」那一行，
   按旁邊的「強制打開」。最後會再問一次「要打開『Farpoint.app』嗎？」：按「**強制打開**」
   （綠色的預設按鈕是「丟到垃圾桶」，別按錯），需要的話輸入密碼。只需要做這一次。

為什麼沒有公證？公證需要付費的 Apple Developer 會員。Farpoint 是免費的個人專案，
所以改用另一種方式讓你放心：每個版本都由 GitHub Actions 公開建置，
附上你可以自己檢查的校驗碼與建置來源證明（第 2 步）。請不要為了打開它而關閉 Gatekeeper。

## 隱私與安全

- **零權限**：不需要通知、相機、麥克風、輔助使用或輸入監控權限。
- 不連網、不收集使用數據、不需要帳號。
- 在沙盒中執行，並啟用 Hardened Runtime。
- 沒有第三方依賴。

你可以自己檢查（下載的版本請改用 `/Applications/Farpoint.app`）：

```bash
codesign -d --entitlements - build/Farpoint.app
```

列出的唯一 entitlement 是 `com.apple.security.app-sandbox`。

完整的安全模型與漏洞回報方式，請見 [SECURITY.md](SECURITY.md)（英文）。

## 已知限制

- App 以全螢幕執行、選單列被隱藏時，你看不到提醒。
- 在有瀏海的 MacBook 上，選單列圖示太多時，macOS 可能會把它藏起來。

## 從原始碼建置

需要 macOS 14 以上，以及支援 Swift 6 的 Xcode（或 Xcode Command Line Tools）。

```bash
git clone https://github.com/kimjcode/farpoint.git
cd farpoint
scripts/build-app.sh
open build/Farpoint.app
```

建置出來的 App 使用 ad-hoc 簽署，僅供本機使用。

## 參與貢獻

請見 [CONTRIBUTING.md](CONTRIBUTING.md)（英文）。

## 授權

[MIT](LICENSE)

Farpoint 是幫助養成習慣的工具，不是醫療建議。如果眼睛不舒服，請找眼科醫師。
