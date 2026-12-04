# Farpoint

**Gentle 20-20-20 eye care for your Mac menu bar.**

Every 20 minutes of screen time, look at something 20 feet (6 m) away for 20 seconds.
Farpoint keeps that habit for you, without getting in your way.

> In optometry, the *far point* is the farthest distance the eye can focus on
> while its focusing muscle is fully relaxed. For a healthy eye it is effectively
> infinity: anything beyond about 6 m. That is where Farpoint sends your eyes.

## How it works

Farpoint is gentle and silent. It never plays a sound, never sends a
notification and never covers your screen. Everything happens in one small
eye icon in your menu bar.

| The eye… | Meaning |
|---|---|
| is open | Counting your screen time. |
| blinks slowly, then waits in color | 20 minutes are up. Click it. |
| looks into the distance | Look at something 6 m away for 20 seconds. It returns to normal by itself. |
| sleeps | Paused. |

- Only real screen time counts. Step away for 5 minutes, lock the screen or
  let the Mac sleep, and the timer starts over.
- If you're busy, the eye blinks again every 10 minutes. It never gets louder.
- Work interval, reminder interval and idle threshold are configurable.
- Pick the eye you like from the menu: every style is shown with a preview.
- "How Farpoint Works…" in the menu explains the eye and what to do. It also opens once on first launch.
- "About the 20-20-20 Rule…" explains why the rule helps, with sources.
- Optionally opens at login.
- In English and Traditional Chinese, following your system language.

The blinking eye is also a hint: we blink far less while looking at a screen.

> Status: early development. The reminder cycle and settings work; the icon design is still being chosen.
> See [docs/SPEC.md](docs/SPEC.md) for the full specification (in Traditional Chinese).

## Privacy and security

- **Zero permissions.** No notifications, camera, microphone, accessibility or input monitoring.
- No network access, no analytics, no account.
- Sandboxed, with the Hardened Runtime.
- No third-party dependencies.

## Known limitations

- When an app is in full screen and the menu bar is hidden, you won't see the reminder.
- On MacBooks with a notch, macOS may hide menu bar icons when there are too many.

Both are the price of staying silent and permission-free.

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
時間到時，選單列的眼睛會慢慢眨眼；點一下，它會「望向遠方」20 秒，然後自動重新計時。如果你在忙沒處理，每 10 分鐘會再溫柔地眨一次眼。
不出聲、不跳通知、不搶畫面、不連網，也不需要任何權限。完整規格見 [docs/SPEC.md](docs/SPEC.md)。

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)

Farpoint is a habit tool, not medical advice. If your eyes hurt, see an eye doctor.
