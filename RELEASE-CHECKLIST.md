# FolikText 1.0 release checks

- On iPhone and iPad, start `.txt` and `.md` drafts, cancel a first save, relaunch and recover, then save. Reopen from Files and verify a second Save updates the same file.
- Repeat in a disposable iCloud Drive folder on a signed-in device. Verify original file identity, changed bytes, and no duplicate. Do not use a personal document for testing.
- From Files, open `.txt` and `.md` via **Open With → FolikText**. With an unsaved draft open, verify both canceling the switch and keeping the draft before switching. Use **Share File → Save to Files** for a clean file and an edited draft; compare exported bytes and verify the original is unchanged.
- On iPhone Duo, select text in a disposable unsaved Markdown draft. In Device Hub or on hardware, go from closed to partially open to fully open and back. Check that the text, caret or selection, keyboard, and Save action survive. Confirm the preview does not cover the fold, then save and reopen.
- Test Find & Replace, including ⌘F with a hardware keyboard, and verify that the change survives save and reopen. Check Settings with VoiceOver and large text.
- Run `swift test`, the simulator suite, and the Release build. Run GitHub Actions on the exact source intended for publication.
- Before distribution: confirm the target repository and source link, signing team and App Store record, public privacy-policy URL, screenshots, and release notes.
- Create the three consumable tip products in App Store Connect (`com.x3nllc.FolikText.tip.small`, `.medium`, and `.large`, using the same prefix), including localization, prices and review screenshots. Verify the catalog and purchase in Apple's sandbox, and submit the first purchases with version 1.0. Tips unlock nothing.
