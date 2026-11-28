# kkPaw Versioning Policy

`kkPaw` follows [Semantic Versioning 2.0.0](https://semver.org/) (`MAJOR.MINOR.PATCH`), starting at **`1.0.0`**.

## Version Format

| Field | Location | Example | Rule |
| --- | --- | --- | --- |
| Marketing version | `Resources/Info.plist` -> `CFBundleShortVersionString` | `1.0.0` | `MAJOR.MINOR.PATCH` |
| Build number | `Resources/Info.plist` -> `CFBundleVersion` | `100` | Strictly monotonically increasing integer (`100` for `1.0.0`, e.g. `101` for `1.0.1`, `110` for `1.1.0`, `200` for `2.0.0`). Never decrease or reuse a build number. |
| Git release tag | Git tags | `v1.0.0` | Always prefixed with lowercase `v`: `vX.Y.Z` |
| Release artifacts | `dist/` | `kkPaw-v1.0.0-macOS-Universal.dmg` / `.zip` | Derived automatically from `CFBundleShortVersionString` |

## When to Bump

- **PATCH (`1.0.x`)**: Bug fixes, permission/signing/notarization fixes, performance improvements, and minor visual or copy polish without changing user-facing behavior.
- **MINOR (`1.x.0`)**: New cat coats, eye themes, keyboard themes, animations, interactions, menu options, or other backwards-compatible features.
- **MAJOR (`x.0.0`)**: Breaking changes to preferences/storage, minimum macOS requirement bumps, or major architecture/UX overhauls.

## Release Checklist

1. Bump both `CFBundleShortVersionString` and `CFBundleVersion` in `Resources/Info.plist`.
2. Build & verify Universal binary (`./build.sh --universal`) and notarize (`./scripts/notarize-app.sh`).
3. Tag the release commit with `git tag vX.Y.Z`.
