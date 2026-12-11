# Contributing to FolikText

Keep the editor focused: native controls, standard text files, explicit saves, and no account or telemetry. A small fix with a reproducible test is welcome.

- Run `swift test` for file and recovery behavior. Run `xcodegen` and open the generated project for simulator work. Do not commit the generated Xcode project or simulator artifacts.
- For editor or Files changes, describe the simulator, file type, steps, and expected result. Use disposable files. Check the original bytes when changing save behavior, and distinguish a closed-Duo result from a fold-transition result.
- For icon edits, change `Design/RenderAppIcon.swift` and run `swift Design/RenderAppIcon.swift "$PWD"`. Keep the source and all three PNGs together. Confirm the AppIcon compiles and check the mark at home-screen size.
- Good first contributions: a test for an encoding edge case; a VoiceOver review of the draft recovery screen; a reproduction of a Files-provider issue using a synthetic file.
