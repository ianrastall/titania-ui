# titania-ui

- Follow `D:\titania\AGENTS.md` and the standards in `D:\titania\design-specs`. A change to a visible value changes `style.md` in the same piece of work, and the reverse.
- `design-specs/` here is the published copy of `D:\titania\design-specs`. Change both together and keep them identical.
- Every Titania app depends on this repository through a tag. Keep the public headers, CMake functions and tool parameters compatible within a minor version, and say in the commit what an app must change to adopt a new tag.
- The library links Qt Widgets and compiles with warnings as errors. Test with the shipped presets inside `D:\titania\toolchain\Enter-Toolchain.ps1`.
- When changing `template/` or `tools/New-TitaniaApp.ps1`, generate an app, build it with both presets, run its tests, build its installer and run `installer\test.ps1`, then delete the generated app.
