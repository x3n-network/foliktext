# FolikText

A native plain-text and Markdown editor for iPhone and iPad. Open a file from Files, edit it and save it in place. No account, subscription or analytics.

[Website](https://x3n.network/opensource/foliktext/) · [Privacy policy](https://x3n.network/opensource/foliktext/privacy/) · [Build locally](#build-locally) · [MIT license](LICENSE)

## A weekend on the coast

Write the itinerary in Markdown and check the formatted plan alongside it on an unfolded iPhone Duo.

![Coast.md with Markdown on the left and the formatted itinerary on the right](docs/screenshots/preview.png)

| Jump to a heading | Write in dark mode | Reopen a file |
| :---: | :---: | :---: |
| ![Coast.md outline](docs/screenshots/outline.png) | ![Field notes in dark mode](docs/screenshots/dark.png) | ![Three recent documents](docs/screenshots/recent.png) |

FolikText 1.0 has been submitted to the App Store. These screenshots show the 1.0 interface.

**Known issue in 1.0:** If Apple approves a pending tip while Settings is open, the Tip Jar may still say it’s pending. Check your Apple purchase history before trying again to avoid a second tip.

FolikText also opens plain-text source code, logs, CSV, JSON and files with custom extensions or no extension. It has no app-operated sync or third-party runtime dependencies.

## Build locally

Use Xcode 27.1 or newer (tested toolchain: 27.2) and [XcodeGen](https://github.com/yonaskolb/XcodeGen). Deployment target: iOS/iPadOS 18.

```sh
xcodegen
open FolikText.xcodeproj
swift test
```

Select an iPhone, iPad, or iPhone Duo simulator in the FolikText scheme. `testEditorSaveCloseAndReopen` creates a disposable DEBUG-only fixture. For `testFilesEditSaveAndReopen`, first place a disposable UTF-8 Markdown file named `Folik-Provider-QA.md` at the root of On My iPhone / On My iPad on the test device. The test edits that file in place. For `testGenericTextRoundTripAndFormattedFileRejection`, also seed `Folik-QA-Text.sampletext` (UTF-16 LE with BOM, containing `Source text 🌱`) and `Folik-QA-Formatted.rtf` (a disposable RTF) at the root.

For `testFilesOpenWithFolikTextPreservesAnOpenDraft`, seed two disposable UTF-8 files at the same root: `Folik-Interop-QA.txt` containing `Plain inbound source 🌱` and `Folik-Interop-QA.md` containing `# Markdown inbound source 🌱`, each ending in a newline. The share-sheet byte test runs on Simulator using the DEBUG fixture.

## Editing and saving

- In Files, use **Open With → FolikText** for `.txt`, `.md`, and `.markdown`. If a document is already open, FolikText asks before switching and saves unsaved changes as a local recovery draft, not to the original file.
- Use **Share File** in the editor to send a file through the iOS share sheet. It shares a copy of the saved bytes or a snapshot of the current draft with its filename and encoding; sharing does not save changes to the original.
- **New File** starts a blank Plain Text or Markdown draft. The first **Save** asks for a name and location in Files; later saves update that same document. Canceling the picker leaves the draft open, and typed text can be recovered after relaunch.

- Edit UTF-8 (including ASCII), UTF-16 and UTF-32 with a byte-order mark, independent of filename for regular text files. Edits preserve the encoding, BOM, and uniform LF, CRLF, or CR line endings. Unchanged bytes are not rewritten. After an edit, mixed line endings use the predominant style (LF wins a tie involving LF).
- Word, Pages, PDF, RTF and other formatted or binary documents are not edited as plain text. Legacy code pages and BOM-less UTF-16/32 are not auto-detected.
- Explicit, coordinated atomic Save, guarded against external changes or a missing original. FolikText keeps local recovery drafts outside Files and excludes them from backups. After a relaunch, recover a draft from the Files screen and use **Save a Copy** to keep it without writing over its original. A failed original save also offers **Save a Copy**.
- Native text input and keyboard shortcuts (⌘O, ⌘S). Markdown preview supports headings, nested lists, tasks, quotes, fenced code and tables on-device. It is not a full browser renderer.
- Recent Files remembers up to five file references locally. Clear the list or turn off Remember Recent Files in Settings.
- Native adaptive toolbar on iPhone Duo. The editor keeps the same view identity as geometry changes and the layout reacts to active fold divisions through SwiftUI reserved regions on iOS 27.1+. See [Apple’s Duo preparation guide](https://developer.apple.com/iphone-duo/prepare).

- Open **Find & Replace** with the magnifying glass or ⌘F. Tap the format label above your text for **Document Info**, word, character, and line counts, and **Go to Line**. Line numbers count actual line breaks, not visual wrapping.
- For Markdown, **Document Info** lists `#` through `######` headings with their source line numbers. Tap a heading to jump to it and keep typing. The outline skips fenced code blocks.
- From the Files screen, use **Settings → Editor → Show Line Numbers**. It is off by default, remembers your choice, and numbers source lines, not wrapped rows.
- **Settings → Appearance** lets you choose System, Light, or Dark. System follows your device and is the default.
- **Settings → Support FolikText** offers optional Apple in-app tips when available. Tips unlock nothing. The Xcode run scheme uses `QA/FolikText.storekit` for local testing; that configuration is not shipped in the release app.
- Settings also includes touch-first help, privacy information, feedback, and links to other X3N apps. **Legal** links separately to the Apple Standard EULA and the MIT source license. The tip artwork and purchase celebration are adapted from [FolikPDF](https://github.com/x3n-network/FolikPDF).

See the [1.0 release checklist](RELEASE-CHECKLIST.md) for device, file provider and publication checks.

MIT licensed. See [LICENSE](LICENSE).
