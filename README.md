# FlexTube

A personal, open-source YouTube enhancement for iOS featuring a clean, lightweight iOS 18–inspired interface with all power features intact.

Based on [itzzace/ytkace](https://github.com/itzzace/ytkace) under the MIT License.

## Features

| Area | Included |
|---|---|
| Ad blocking | Video, feed and Shorts ads, Shorts sticker ads, product tags and Premium prompts |
| Downloads | Video, audio, Shorts and whole-playlist downloads, with a default quality, audio language and embedded subtitles; save to the library, Photos or the share sheet; sorting; backup and restore |
| Queue | Play next or play last without Premium, with reorder, swipe to remove, shuffle, loop and clear |
| Playback | Background audio, PiP, loop, sleep timer, default speed and quality, custom hold speed, auto fullscreen, zoom past 8x, end time, lock screen skip, Keep Playing and an HLS playback fix |
| Player | Speed, quality, loop, PiP and sleep timer buttons; hide any player or fullscreen button; keep controls visible; remove dimming, end screens and autoplay prompts |
| Gestures | Brightness and volume swipes with a YouTube volume boost, swipe, hold and tap to seek, custom double tap and two-finger tap to pause |
| Captions | Default captions and language, captions on AirPlay, and a transcript button to copy or share them |
| SponsorBlock | Category controls, progress markers, skip modes, skip notices and sounds, a player button to vote and submit segments, and DeArrow titles and thumbnails |
| Return YouTube Dislike | Dislike counts on videos and Shorts, with optional vote submission |
| Shorts | Limit, auto-scroll, play once, speed, progress bar, pinch to fullscreen, button cleanup, and hiding live Shorts, posts and pause suggestions |
| Home & Feed | Normal Home layout, stop feed previews, and remove Shorts shelves, mixes, posts, live videos, playables, AI summaries, filter chips and the Subscriptions channel list |
| AI channels | Hide channels on the AiSList blocklist and report AI channels from the ⋯ menu |
| Watch Page | Edit the button row; hide comments, comment GIFs and suggested videos |
| Sharing and links | iOS share sheet, share at the current time, clean copied links and open links directly |
| Interface | Clean native iOS 18 inset-grouped settings, subtle system frosted materials, OLED black, 120 Hz on ProMotion screens, classic font, skip launch animation, menu and top bar cleanup, hold to copy text, enlarge avatars and save post images |
| Liquid Glass (Optional) | Optional glass tab bar, top bar buttons, menus, sheets, player buttons and FlexTube popups on iOS 26, with shrink on scroll and a selected tab color |
| Tabs | Hide, reorder, rename and add YouTube destinations, with frosted or label-free tab bars |
| iPhone Duo | System tab bar in every position, video above the crease with controls below when half open like a laptop, the status bar hidden over the watch page video, and fullscreen video moved clear of the camera |
| Library | Downloaded video, Shorts and audio players with resume support |
| Settings | Quick Setup on first launch, native large-title searchable settings, 17 languages and a native YouTube settings section |

## Compatibility

- **iOS:** 15.0 and newer (tweak packages); the prebuilt IPAs follow their YouTube base
- **Architecture:** arm64
- **FlexTube:** 1.3.2

YouTube 21.51.1 requires iOS 17, so two IPAs can be built:

| IPA | YouTube base | iOS |
| --- | --- | --- |
| `FlexTube_1.3.2_YouTube_iOS16_21.33.6.ipa` | 21.33.6 | 16.0 and newer |
| `FlexTube_1.3.2_YouTube_21.51.1.ipa` | 21.51.1 | 17.0 and newer |

Pick the 21.51.1 build unless you are on iOS 16. Either one installs with TrollStore or a developer-certificate sideloader.

## Install

**Jailbroken.** Add the repository in Sileo, Zebra or Cydia:

```
https://sevaleva-flex.github.io/FlexTube/
```

Rootless and roothide packages are both built by CI.

**Sideloaded.** Download the IPA for your iOS version from the [latest release](https://github.com/sevaleva-flex/FlexTube/releases/latest) (or GitHub Actions artifacts) and install it with TrollStore, AltStore, SideStore or LiveContainer.

**Open in FlexTube.** Sideloaded IPAs include a Safari extension that opens YouTube links in the app. Go to Settings → Apps → Safari → Extensions → Open in FlexTube (Settings → Safari on older iOS versions). Turn it on, set YouTube website access to **Allow**, then reload any open YouTube tabs.

## Build

Enable GitHub Actions, open the **IPA** workflow and provide a direct link to a decrypted YouTube IPA you are legally allowed to use. The completed workflow provides the injected IPA as an artifact. The **Deb** workflow builds the tweak package.

To build both IPAs in one run, fill in the second URL field as well: the workflow takes an iOS 16 base (21.33.6) and an optional iOS 17+ base (21.51.1), and uploads them as separate artifacts. Leaving the second field empty builds a single IPA.

## Settings

Open the FlexTube tab and tap the gear, or open YouTube Settings and choose FlexTube.
Both pages carry the same options, and both support searching settings.

## Privacy

FlexTube has no activation service, analytics or telemetry. Update Alerts, when on, checks GitHub once a day.

## Notes

- Hooks are installed by name through the helpers in `Tweak/Runtime/Hooking.h`,
  not a hooking framework, so a missing class or selector fails quietly instead
  of crashing on older YouTube versions.
- New user-facing strings go through `YTKACELocalized` and belong in
  `Resources/FlexTube.bundle/en.lproj/Localizable.strings`.

## License

FlexTube source is available under the [MIT License](LICENSE). Based on [YTKACE](https://github.com/itzzace/ytkace). See [Third-Party Notices](THIRD_PARTY_NOTICES.md) for components and services with separate terms.
