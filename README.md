# Farpoint

English | [繁體中文](README.zh-Hant.md)

**The 20-20-20 reminder that never interrupts you.**

Every 20 minutes of screen time, look at something 20 feet (6 m) away for 20 seconds.
Farpoint keeps that habit for you with one small eye in your menu bar:
no pop-ups, no sounds, no permissions.

<p align="center">
  <img src="docs/images/flow-lashes.gif" width="340" alt="The eye counting, turning orange and glancing around when time is up, clicked, then teal and looking into the distance">
  <img src="docs/images/flow-cat.gif" width="340" alt="The same flow with the cat face style">
</p>
<p align="center"><sub>Counting → time's up, glancing around → click → looking far. Pick from 12 eyes, or Random.</sub></p>

> In optometry, the *far point* is the farthest distance the eye can focus on
> while its focusing muscle is fully relaxed. For a healthy eye it is effectively
> infinity: anything beyond about 6 m. That is where Farpoint sends your eyes.

## Why Farpoint

Most break reminders get uninstalled for the same reason: they go off in the
middle of a call, a presentation or a train of thought. Farpoint does the opposite.

- **It never interrupts you.** No full-screen break, no dimming, no notification,
  no sound. Because it never takes over your screen, it doesn't need to watch
  your microphone or camera to guess when you're in a meeting.
- **It waits for you.** When time is up, the eye waits until you click it,
  whenever suits you. A notification is gone in seconds; Farpoint isn't. If you're
  busy, it keeps glancing around for you, and it never gets louder.
- **The icon shows you what to do.** While counting, the eye blinks naturally,
  a hint to blink yourself: we blink far less while looking at a screen.
  During the break it looks into the distance, and so do you.
- **Zero permissions, and you can check.** The only entitlement is the App Sandbox,
  and the build fails if anything else is added. See [Privacy and security](#privacy-and-security).
- **Small and native.** Swift, no third-party dependencies, under 1 MB.

If you want breaks that make you stop, Farpoint isn't for you:
[Stretchly](https://github.com/hovancik/stretchly) and
[BreakTimer](https://github.com/tom-james-watson/breaktimer-app) do that well.

## How it works

Everything happens in one small eye icon in your menu bar.

![The eye on a light and a dark menu bar: counting, break due (orange), looking far (teal, with a star), paused](docs/images/menu-bar-states.png)

| The eye… | Meaning |
|---|---|
| is open and blinks naturally | Counting your screen time. |
| turns orange and glances left and right, with a slow blink now and then | 20 minutes are up. Click it. |
| turns teal and looks into the distance, a small star following its gaze | Look at something 6 m away for 20 seconds. It returns to normal by itself. |
| sleeps | Paused. |

- Only real screen time counts. Step away for 5 minutes, lock the screen or
  let the Mac sleep, and the timer starts over.
- Work interval, how a due break reminds you (keep glancing, or only every so
  often), idle threshold and how often the eye blinks while counting are all configurable.
  An experimental option, off by default, flashes the icon briefly the moment a break is due.
- Pick the eye you like from the menu: every style is shown with a preview.
  Or choose Random, and the eye changes to another style after every break.
  Random also hides a couple of eyes you won't find in the menu.
- "How Farpoint Works…" in the menu explains the eye and what to do. It also opens once on first launch.
- "About the 20-20-20 Rule…" explains why the rule helps, with sources.
- Optionally opens at login.
- In English and Traditional Chinese, following your system language.

> Status: v0.1.0 is out. Download it from [Releases](https://github.com/kimjcode/farpoint/releases/latest) (see [Install](#install)).
> See [docs/SPEC.md](docs/SPEC.md) for the full specification (in Traditional Chinese).

## Install

Requires macOS 14 or later, on Apple silicon or Intel.

1. Download `Farpoint-x.y.z.zip` and `Farpoint-x.y.z.zip.sha256` from the
   [latest release](https://github.com/kimjcode/farpoint/releases/latest).
2. Check the download. In Terminal, go to the folder where you saved both files
   (usually `cd ~/Downloads`) and run:

   ```bash
   shasum -a 256 -c Farpoint-*.zip.sha256
   gh attestation verify Farpoint-*.zip --repo kimjcode/farpoint
   ```

   If that folder holds more than one Farpoint download, type the full file name instead.

   The first line should print `OK`: the file arrived intact. The second needs the
   [GitHub CLI](https://cli.github.com). It proves the zip was built by this
   repository's GitHub Actions from its public source, not uploaded by hand.
   It should show `✓ Verification succeeded!`. This is the stronger check.
3. Unzip it and drag `Farpoint.app` into the Applications folder.
4. Open Farpoint. The first time, macOS says "Farpoint.app" Not Opened: Apple
   could not verify it is free of malware, because Farpoint isn't notarized by
   Apple. Click **Done** (not Move to Trash), then open
   **System Settings → Privacy & Security**, scroll down to "Farpoint.app" was
   blocked to protect your Mac, and click **Open Anyway** next to it. A last
   dialog asks Open "Farpoint.app"?: click **Open Anyway** again (the highlighted
   button is Move to Trash, so don't press Return), and enter your password if
   asked. You only need to do this once.

Why isn't it notarized? Notarization needs a paid Apple Developer membership.
Farpoint is a free side project, so instead every release is built in the open
by GitHub Actions, with a checksum and build provenance you can check yourself
(step 2). Please don't turn off Gatekeeper to open it.

## Privacy and security

- **Zero permissions.** No notifications, camera, microphone, accessibility or input monitoring.
- No network access, no analytics, no account.
- Sandboxed, with the Hardened Runtime.
- No third-party dependencies.

Check it yourself (for a downloaded copy, use `/Applications/Farpoint.app`):

```bash
codesign -d --entitlements - build/Farpoint.app
```

The only entitlement listed is `com.apple.security.app-sandbox`.

See [SECURITY.md](SECURITY.md) for the full security model and how to report a vulnerability.

## Known limitations

- When an app is in full screen and the menu bar is hidden, you won't see the reminder.
- On MacBooks with a notch, macOS may hide menu bar icons when there are too many.

## Build from source

Requires macOS 14 or later and Xcode (or the Xcode Command Line Tools) with Swift 6.

```bash
git clone https://github.com/kimjcode/farpoint.git
cd farpoint
scripts/build-app.sh
open build/Farpoint.app
```

The build is ad-hoc signed for local use.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)

Farpoint is a habit tool, not medical advice. If your eyes hurt, see an eye doctor.
