# FlexTube Maintenance & Upstream Sync Rules

This repository (`sevaleva-flex/FlexTube`) is a personal fork of `itzzace/ytkace`.

## Core Invariants (Always Preserve)

1. **Branding — FlexTube:**
   - Package ID: `com.sevalevaflex.flextube`, library `FlexTube.dylib`, bundle `FlexTube.bundle`, filter `FlexTube.plist`, Safari extension `OpenInFlexTube.appex` (`Open in FlexTube`).
   - All user-facing strings, localizations (`Resources/FlexTube.bundle/*.lproj/Localizable.strings`), settings headers, welcome sheet, backup filenames, and docs use **FlexTube** and `sevaleva-flex/FlexTube`.
   - Keep internal Objective-C/C symbol names (`YTKACE*`) and preference keys (`YTKACE.Preference.*`) unchanged so upstream merges remain clean and backups stay compatible.
   - Never restore `.github/FUNDING.yml` or upstream Telegram/donation links.

2. **UI Design — Lightweight Native iOS 18 Style (100% of features preserved):**
   - Avoid heavy iOS 26 Liquid Glass / neon red glow / forced flat dark-only surfaces.
   - Use adaptive iOS 18 system materials (`UIBlurEffectStyleSystemChromeMaterial` / `SystemThinMaterial`), `UITableViewStyleInsetGrouped`, native `UINavigationBar` large titles, `UISearchController`, `UIColor.systemRedColor`, and classic docked iOS 18 tab bar default (`YTKACE.Preference.Tabs.GlassMode = @3`).
   - Keep 100% of tweak features intact.

3. **Single IPA Build & Release Policy:**
   - Build only **1 IPA** (YouTube 21.51.1 for iOS 17+ — no duplicate iOS 16 build).
   - Maintain independent FlexTube versioning in `control`: `1.0`, `1.1`, `1.2`, ...
   - Publish each release to GitHub Releases (`v1.0`, `v1.1`, ...) with the `.ipa` attached directly (`FlexTube_<version>_YouTube_<yt_version>.ipa`).
   - Notify Telegram via GitHub Actions secrets (`TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID`) with a direct `.ipa` download button.

## Manual Upstream Sync Procedure (When `upstream-sync.yml` Reports a Conflict)

1. Fetch upstream `itzzace/ytkace` latest release tag and merge into a sync branch from `main`.
2. Resolve conflicts while preserving all **Core Invariants** above; rebrand any newly added user-facing strings from `YTKACE` → `FlexTube` and keep new UI screens consistent with the lightweight iOS 18 design.
3. Bump `Version:` in `control` (`major.minor` → `major.(minor+1)`) and update `.upstream-version` to the new upstream tag.
4. Run `python3 -m unittest discover -s Tests -v`.
5. Push branch / open PR (or merge if asked), then trigger `.github/workflows/build-ipa.yml` with `release_tag=v<version>` and `upstream_tag=<upstream_tag>` so GitHub Actions builds the single IPA, publishes the Release, and sends the Telegram notification.
