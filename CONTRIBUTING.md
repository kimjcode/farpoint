# Contributing to Farpoint

Thanks for helping! Farpoint is small on purpose. Please read this before opening a pull request.

## Principles

Every change must keep these true:

1. **Gentle and silent.** No sounds, no notifications, no overlays.
2. **Zero permissions.** The only entitlement is `com.apple.security.app-sandbox`.
3. **No network.** Not for updates, not for analytics, not for anything.
4. **No third-party dependencies.** Apple frameworks only.
5. **Does one thing.** Features outside the 20-20-20 rule belong in another app.

See the [non-goals in the spec](docs/SPEC.md#9-不做的事non-goals).
If you're unsure whether an idea fits, open an issue first.

## Development

Requires macOS 14+ and Xcode (or the Command Line Tools) with Swift 6.

```bash
swift test               # unit tests
scripts/build-app.sh     # build, sign and verify build/Farpoint.app
open build/Farpoint.app

scripts/build-app.sh --debug   # debug build with a Debug menu (jump to a break, fast time, preview each icon state)
open build/debug/Farpoint.app
```

- Timing and state rules live in `FarpointCore` and must be covered by unit tests.
- Every user-facing string goes through `L("key")`, mostly in `Sources/Farpoint/Strings.swift`, with the key
  added to both `Support/Localization/en.lproj` and `zh-Hant.lproj` (Taiwan usage).
  Write the key as a literal so the build script can check that both languages have it.
- The app layer (`Sources/Farpoint`) only wires system events in and draws state out.
- Architecture: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Pull requests

- CI must pass: it runs the tests and the build script's security checks.
- Keep each pull request focused on one change.
- A change that adds an entitlement, a network call or a dependency will not be
  accepted unless it was agreed in an issue first, and it must update the
  allowlist in `scripts/build-app.sh`, [SECURITY.md](SECURITY.md) and both READMEs.

## Security issues

Please don't open public issues for vulnerabilities. See [SECURITY.md](SECURITY.md).
