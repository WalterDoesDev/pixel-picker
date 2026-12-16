# Pixel Picker

A small macOS 26 app for comparing Google Pixel phones 8 through 11.

## Run it
1. Open `PixelPicker.xcodeproj` in Xcode 26.
2. Press ⌘R.

The app signs to run locally, so you don't need a developer account. The bundle ID is `com.walter.PixelPicker`.

## Add a phone
Add one line to `PixelPicker/phones.json`, for example:

```json
{"name": "Pixel 11a", "generation": 11, "type": "a", "chip": "Tensor G6", "ram": "8GB", "ramGB": 8, "launchPrice": 499, "screen": "6.3\"", "heat": 3, "speed": 4},
```

`type` is one of `std`, `a`, `pro`, `xl`, `fold`. `heat` and `speed` go from 1 to 5. A new generation shows up in the Generation filter by itself.

## Ask about the phones
Click **Ask** in the toolbar (or press ⌘K) to ask questions in plain English. Pixel Picker uses the AI tools already installed on the Mac, with that person's own login:
- **Claude Code** (the `claude` command), with no tools turned on, so it can only answer.
- **Gemini 4 Argon** through the Gemini CLI (the `gemini` command, model `gemini-4-argon`). Argon is a paid Gemini API model, so the Gemini CLI needs a paid-tier login or API key.

Before anything is sent, a box asks for permission: **Allow Once**, **Always Allow** or **Don't Allow**. To undo Always Allow, open Pixel Picker ▸ Settings (⌘,).

Only the question, the phone list, the selected phone and the last few answers are sent. The app isn't sandboxed, because macOS doesn't let sandboxed apps run other programs.

## Keyboard
- ⌘K: open the Ask window
- ⌘1–⌘5: sort by Newest, Coolest, Fastest, Most RAM, Lowest Price
- ⇧⌘R: reset filters
- ↑/↓: move through the list. Return or a double-click opens the details.
- ⌃⌘I: show or hide the details pane

## Build without a Mac
Every push to `main` builds the app on GitHub (see `.github/workflows/build.yml`). To get it:
1. On the repo's **Actions** tab, open the newest green run.
2. Under **Artifacts**, download **Pixel-Picker**. It holds `Pixel-Picker.zip`, which holds `Pixel Picker.app`.

The app isn't notarized, so macOS blocks it the first time. Open it once, then go to System Settings → Privacy & Security and click **Open Anyway**.
