<div align="center">
  <img src="Sources/Rule34Browser/Resources/Rule34Mascot.svg" alt="Rule34 Browser tag-fox mascot" width="128">

  <h1>Rule34 Browser</h1>

  <p><strong>A polished native macOS app with experimental iPhone, iPad, and Apple TV companions for tag-based browsing and media previews.</strong></p>

  <p>
    <a href="https://github.com/ashongit-dev/Rule34Browser/releases/latest/download/Rule34Browser-1.1.dmg">Download for macOS</a> ·
    <a href="https://ashongit-dev.github.io/Rule34Browser/">Project website</a>
  </p>
</div>

> **Adults 18+ only.** This app connects to Rule34 and may display sexually explicit material. Use it only where lawful and in accordance with the source site's terms.

## Features

- Search with multiple tags separated by spaces or commas.
- Browse image and video results in a responsive gallery.
- Move between results without closing the viewer using the on-screen arrows or keyboard left/right arrows.
- Preview supported videos with native playback controls and fullscreen.
- Save original media to a folder you choose.
- Keep your Rule34 API key in macOS Keychain.
- Enjoy a native SwiftUI interface and a custom, original app mascot.
- Try the experimental tvOS companion with a matching Apple TV app icon, remote-friendly browsing, and automatic playback for supported videos.

## Download and install

Download the latest disk image from [GitHub Releases](https://github.com/ashongit-dev/Rule34Browser/releases/latest/download/Rule34Browser-1.1.dmg).

1. Open `Rule34Browser-1.1.dmg`.
2. Drag **Rule34 Browser** onto the **Applications** shortcut.
3. Eject the installer volume and open the app from Applications.
4. Confirm that you are 18 or older.
5. Choose **API Access** and enter your Rule34 user ID and API key.
6. Choose a download folder, enter tags, and search.

Get API credentials from [Rule34 account options](https://rule34.xxx/index.php?page=account&s=options). The API key is stored in macOS Keychain. Search requests send the configured credentials to `api.rule34.xxx`.

## Apple TV version (experimental)

The tvOS app uses the same mascot as its app icon and supports multi-tag search, remote-friendly browsing, image previews, and automatic playback for supported videos. It is a browser only; media downloads are available in the macOS app.

To try it in the tvOS Simulator, open `Rule34BrowserTV.xcodeproj` in Xcode and choose the `Rule34BrowserTV` scheme. For your Apple TV, connect and pair it with Xcode, select your development team under **Signing & Capabilities**, then choose the device and run the app. The Apple TV must have Developer Mode enabled. The target requires tvOS 17 or later.

The app also builds from the command line for the simulator:

```sh
xcodebuild -project Rule34BrowserTV.xcodeproj \
  -scheme Rule34BrowserTV \
  -destination 'platform=tvOS Simulator,name=Apple TV 4K (3rd generation)' \
  CODE_SIGNING_ALLOWED=NO build
```

## iPhone and iPad version (experimental)

The iOS app reuses the shared search and API code and provides touch-friendly browsing, image previews, automatic playback for supported videos, direct image saving to Photos, and a native share sheet for saving original media to Files or another app. It requires iOS 17 or later. The first image save prompts for add-only photo-library access.

Download the [unsigned iOS IPA](https://github.com/ashongit-dev/Rule34Browser/releases/download/ios-v1.0/Rule34Browser-iOS-unsigned.ipa) and import it into AltStore, Sideloadly, or another sideloading tool. The IPA is intentionally unsigned so the tool can sign it with your Apple ID; a developer-signed IPA would be tied to the developer's provisioning profile and registered devices. Free Apple development profiles generally need to be refreshed every 7 days.

To run it directly from Xcode, open `Rule34BrowserTV.xcodeproj`, choose the `Rule34BrowserIOS` scheme, connect the iPhone or iPad, select your development team under **Signing & Capabilities**, trust the developer profile on the device if prompted, then run the app. Enable Developer Mode if iOS requests it.

To build for the iOS Simulator:

```sh
xcodebuild -project Rule34BrowserTV.xcodeproj \
  -scheme Rule34BrowserIOS \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  CODE_SIGNING_ALLOWED=NO build
```

Create an unsigned IPA for a sideloading tool:

```sh
sh Scripts/package-ios-ipa.sh
```

The script builds a Release app for generic iOS and writes `dist/Rule34Browser-iOS-unsigned.ipa`. Import that file into your sideloading tool and sign it with your Apple ID.

Regenerate the layered tvOS app icon and the website preview image:

```sh
swift Scripts/generate-tvos-app-icon.swift \
  Sources/Rule34Browser/Resources/Rule34Mascot.svg \
  Sources/Rule34BrowserTV/Assets.xcassets/AppIcon.brandassets \
  Resources/Rule34BrowserTVAppIcon.png
```

## Build from source

### Requirements

- macOS 13 or later
- Xcode command-line tools and Swift 5.9 or later
- `hdiutil` and `SetFile` for creating the styled DMG

Run the app during development:

```sh
swift run
```

Run tests:

```sh
swift test
```

Build the app bundle:

```sh
./Scripts/build-app.sh
open dist/Rule34Browser.app
```

Build the drag-and-drop DMG:

```sh
./Scripts/build-dmg.sh
open dist/Rule34Browser-1.1.dmg
```

The DMG build creates a custom installer background, an Applications shortcut, and a pre-arranged Finder window.

## Media and compatibility

Images and supported videos are previewed in the app. Video formats that macOS cannot preview are shown with an available thumbnail and can still be downloaded in their original format. Fullscreen is available through the native video controls for supported videos.

Downloads are saved to the selected folder. If that folder is moved or removed, choose another folder in the app.

## Responsible use

Rule34 Browser is an independent client and is not affiliated with Rule34. This project does not reproduce Rule34 branding; its illustration is an original design. The Rule34 API terms prohibit advertisements and paywalls in API clients. Please respect copyright, consent, age, and local laws when browsing or saving media.

## Project links

- **Releases:** `https://github.com/ashongit-dev/Rule34Browser/releases`
- **Source:** `https://github.com/ashongit-dev/Rule34Browser`
- **Website:** [https://ashongit-dev.github.io/Rule34Browser/](https://ashongit-dev.github.io/Rule34Browser/)
