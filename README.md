# Farpoint

**Gentle 20-20-20 eye care for your Mac menu bar.**

Every 20 minutes of screen time, look at something 20 feet (6 m) away for 20 seconds.
Farpoint keeps that habit for you, without getting in your way.

> In optometry, the *far point* is the farthest distance the eye can focus on
> while its focusing muscle is fully relaxed. For a healthy eye it is effectively
> infinity: anything beyond about 6 m. That is where Farpoint sends your eyes.

## How it works (planned)

- An eye icon lives in your menu bar.
- After 20 minutes it changes color and sends a notification. It stays that way
  until you click it, which resets the timer.
- If you are busy and don't respond, it reminds you again gently every
  10 minutes. Both intervals are configurable.
- No full-screen overlays, no dimming, no blocking your work.

> Status: early development. The current build is a menu bar skeleton.

## Privacy and security

- No network access, no analytics, no account.
- Sandboxed, with the Hardened Runtime. The only permission asked for is notifications.
- No third-party dependencies.

See [SECURITY.md](SECURITY.md) for the full security model and how to report a vulnerability.

## Build from source

Requires macOS 14 or later and Xcode (or the Xcode Command Line Tools) with Swift 6.

```bash
git clone https://github.com/kimjcode/farpoint.git
cd farpoint
scripts/build-app.sh
open build/Farpoint.app
```

The build is ad-hoc signed for local use.

## 繁體中文

Farpoint 是一個 macOS 選單列小工具，幫你落實「20-20-20 護眼法則」：每看螢幕 20 分鐘，就看向 6 公尺外的遠方 20 秒。
時間到時，選單列的眼睛圖示會變色並跳出通知，直到你點一下才重新計時；如果你在忙沒處理，會每 10 分鐘溫和地再提醒一次。
不連網、不收集資料、不搶畫面。

## License

[MIT](LICENSE)
