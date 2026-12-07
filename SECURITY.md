# Security Policy

## Reporting a vulnerability

Please **do not** open a public issue for security problems.

Report privately through GitHub:
**Security → Advisories → Report a vulnerability** on this repository.

You can expect an acknowledgement within 7 days. Once a fix is released,
the advisory will be published and you will be credited unless you ask otherwise.

## Supported versions

Only the latest release receives security fixes.

## Security model

Farpoint is designed to need as little trust as possible:

| Area | Commitment |
|---|---|
| Network | No network access. The app is sandboxed without the network entitlement, so it cannot make connections. |
| Files | No access to your files. |
| Permissions | None. No notifications, camera, microphone, accessibility, input monitoring or screen recording. |
| Activity detection | Reads only *how many seconds since the last input event*, never what was typed or clicked. |
| Data | Only your settings, your icon style and whether the guide has been shown are stored, locally in macOS user defaults. No usage history. Nothing is collected or sent anywhere. |
| Dependencies | No third-party code. Only Apple frameworks. |
| Runtime | App Sandbox and Hardened Runtime are always on. |

The build script (`scripts/build-app.sh`) enforces an entitlements allowlist
and verifies the signature, the hardened runtime and the signed entitlements
on every build, locally and in CI. Any change that adds an entitlement must
update that allowlist and this document in the same pull request.

## Verifying a build

```bash
codesign --verify --strict --verbose=2 Farpoint.app
codesign --display --entitlements - Farpoint.app
```

The second command should list only `com.apple.security.app-sandbox`.
