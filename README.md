# titania-ui

The shared library and tooling for Titania apps: the dark theme and accent, the Settings window, Segoe Fluent command icons, About, docking styles, CMake conventions, the per-user installer, the install check, the style check and the new-app template. It implements [the stack standard](design-specs/stack.md) and [the style standard](design-specs/style.md).

To have a coding agent build an app with it, see [Direct an LLM to use titania-ui](#direct-an-llm-to-use-titania-ui).

## Start an app

```powershell
. D:\titania\toolchain\Enter-Toolchain.ps1
D:\titania\titania-ui\tools\New-TitaniaApp.ps1 -Name 'Example Tool'
```

This creates `D:\titania\example-tool` with `core`, `core_c`, `cli`, `viewmodels`, `app`, the tests, the installer scripts, a monogram icon and a first commit, pinned to the latest titania-ui tag. Building it and running `installer\build.ps1` gives a working `ExampleToolSetup.exe` in the app's root folder.

## Use in an existing app

```cmake
include(FetchContent)
set(TITANIA_UI_REPOSITORY "https://github.com/ianrastall/titania-ui.git" CACHE STRING "titania-ui Git repository")
FetchContent_Declare(titania_ui GIT_REPOSITORY "${TITANIA_UI_REPOSITORY}" GIT_TAG v0.7.1 SOURCE_SUBDIR cmake)
FetchContent_MakeAvailable(titania_ui)        # populates only (SOURCE_SUBDIR has no CMakeLists.txt)
include("${titania_ui_SOURCE_DIR}/cmake/TitaniaBuild.cmake")
titania_configure_project()                   # C++23, MSVC 14.52 check, Qt 6.12, bin/ output folder
# set(TITANIA_UI_DOCKING ON)                  # for titania::ui_docking
add_subdirectory("${titania_ui_SOURCE_DIR}" "${titania_ui_BINARY_DIR}")
```

To work on titania-ui and an app together, set `FETCHCONTENT_SOURCE_DIR_TITANIA_UI` to this folder in the app's `CMakeUserPresets.json`.

| CMake function | Purpose |
| --- | --- |
| `titania_configure_project([QT_COMPONENTS ...])` | C++23 and MSVC switches, the toolchain check, Qt 6.12.x, and `bin/` for every executable and DLL |
| `titania_set_warnings(target [WARNINGS_AS_ERRORS])` | `/W4 /permissive- /utf-8 /Zc:__cplusplus` |
| `titania_add_app(target OUTPUT_NAME DISPLAY_NAME ICON SOURCES)` | WIN32 executable with icon, version resource and `titania::ui` |
| `titania_add_smoke_test(target)` | `app.smoke`: `--smoke-test` under the offscreen platform |
| `titania_add_style_check(paths...)` | `style.check` over app and view-model sources |
| `titania_qt_test_environment(tests...)` | Offscreen platform and Qt DLLs for Qt tests |

| C++ | Purpose |
| --- | --- |
| `titania::prepareProcess`, `titania::initialize` | AppUserModelID, names, `QSettings` scope `Titania/<App>`, theme |
| `titania::readSettings`, `titania::writeSettings` | Ordered asynchronous app settings on the Qt Core-only `titania::settings` target |
| `titania::applyTheme`, `windowsAccentColor`, `storeAccent` | Fusion dark palette with the Windows or custom accent and contrast-checked selection and link colors |
| `titania::SettingsWindow` | The one non-modal Settings window, Appearance first |
| `titania::AccentColorSetting` | Settings > Appearance > Accent color |
| `titania::fluentIcon(glyph::...)` | Resolution-independent Segoe Fluent Icons that follow the palette |
| `titania::showAbout` | Help > About |
| `titania::importLegacySettings` | One-time copy of an app's earlier `QSettings` scope into `Titania/<App>` |
| `titania::styleDockManager` (`titania::ui_docking`) | Qt Advanced Docking System 4.5.0 with the Titania style |

| Tool | Purpose |
| --- | --- |
| `tools/New-TitaniaApp.ps1` | Create an app from `template/` |
| `tools/Build-TitaniaInstaller.ps1` | Stage, deploy Qt and the MSVC runtime, and compile `installer/Titania.iss`; `-Files` names files or folders of the build's `bin`, installed at the same relative path, and `-Notices` files or folders for `licenses`; `-DeleteFiles` and `-DeleteFolders` clear what an earlier release left in the install folder; `-FileTypes` with `-FileTypeName` and `-AppDescription` lists the app under Open with and in Default apps for those extensions, never taking a default; `-ReplacesAppId` with `-ReplacesName` uninstalls an earlier app this one replaces |
| `tools/Test-TitaniaInstall.ps1` | Temporary install, Start shortcut and AppUserModelID check, the Open with and Default apps entries, smoke test without the Qt SDK, uninstall |
| `tools/Test-TitaniaStyle.ps1` | The style check |

Settings controls update their in-memory state immediately. Link `titania::settings` from a view model and pass grouped key/value changes to `titania::writeSettings`. Its future completes after the worker syncs the settings. Use a `QFutureWatcher` for the final window-layout save so normal close waits for it while the event loop remains responsive. `titania::readSettings` takes a map of keys and defaults and runs in the same submission order.

## Direct an LLM to use titania-ui

A coding agent that can read files and run commands, such as Claude Code or Codex, can create an app with this library or move an existing Qt Widgets app to it. Give it one of the prompts below, the rules, and a description of the app. The rules are a summary; [the style standard](design-specs/style.md) and [the stack standard](design-specs/stack.md) hold the full detail.

A chat model without file access can write code but cannot build it or run the checks. Paste it the rules, the two standards, the headers in `include/titania`, and `template/app/main.cpp`, `main_window.hpp` and `main_window.cpp`.

### What the computer needs

- 64-bit Windows 10 (1809 or later) or Windows 11
- MSVC 14.52 with a Windows SDK, and an x64 developer prompt that selects that toolset
- Qt 6.12.x for MSVC x64, with `Qt6_ROOT` set to its folder
- CMake 3.28 or later, Ninja and Git
- A vcpkg clone, with `VCPKG_ROOT` set to its folder
- PowerShell 7
- Inno Setup 6, only to build an installer

Paths under `D:\titania` in this repository are from the author's computer. Its `toolchain` folder is not published, so use your own developer prompt in place of `Enter-Toolchain.ps1`. Read `D:\titania\design-specs` as the [`design-specs`](design-specs) folder here.

The presets stop on any compiler other than MSVC 14.52. Configuring with `-DTITANIA_REQUIRE_MSVC_1452=OFF` removes that check, but other compilers are not tested.

### Prompt for a new app

```text
Create a Windows desktop app named "<App name>" with titania-ui.

1. Make a full clone of https://github.com/ianrastall/titania-ui. A shallow clone can lack the release tag the next steps need.
2. Read README.md, design-specs/stack.md, design-specs/style.md, the headers in include/titania, and the files in template/app.
3. In PowerShell 7, run:
   tools\New-TitaniaApp.ps1 -Name '<App name>' -Author '<Your name>' -Destination '<folder>'
4. In the new app, replace the contents of AGENTS.md with the rules from "Rules for the LLM" in the titania-ui README.
5. Before adding features, configure, build and test with the windows-msvc-release presets. Stop and report if anything fails.
6. Build this: <what the app does, its main window, its commands and its settings>.

Follow AGENTS.md. After each change, build and run ctest, and show me the output of any failure.
```

### Prompt for an existing Qt Widgets app

```text
Move this Qt Widgets app to titania-ui.

1. Read README.md, design-specs, include/titania and template/app in https://github.com/ianrastall/titania-ui.
2. List every palette, style, style sheet and color literal in this app, and tell me which ones will change. Wait for my reply.
3. Add titania-ui with the CMake block under "Use in an existing app", pinned to its latest tag.
4. Call titania::prepareProcess before QApplication is constructed and titania::initialize after it, as in template/app/main.cpp.
5. Remove the styling from step 2. Use titania::SettingsWindow, titania::fluentIcon and titania::showAbout where they apply.
6. Add titania_add_style_check for the app's source folders.

Add the rules from "Rules for the LLM" in that README to AGENTS.md. Keep the app's behavior and saved settings. Build and run ctest after each step.
```

`titania::initialize` moves the app's `QSettings` to the `Titania/<App>` scope. `titania::importLegacySettings` copies the values from the earlier scope once.

### Rules for the LLM

Put these in the app's `AGENTS.md`, `CLAUDE.md` or equivalent file.

```markdown
- Follow design-specs/stack.md and design-specs/style.md in https://github.com/ianrastall/titania-ui. Record any exception in `docs/titania-exceptions.md`.
- Use C++23, Qt 6.12 Widgets, and the shipped CMake presets.
- Keep Qt out of `core`, `core_c` and `cli`. View models link Qt Core and Gui only. Widgets hold no domain logic.
- Call `titania::prepareProcess` before constructing `QApplication`, and `titania::initialize` after.
- Do not call `setPalette`, `setStyle` or `setStyleSheet`, and do not write color literals. Take colors from the widget palette or `titania::colors`.
- Use `titania::fluentIcon` for command icons, `titania::SettingsWindow` for settings, and `titania::showAbout` for About.
- The theme is dark only. Do not add a light theme or a theme switch.
- Use spacing of 4, 8, 12, 16, 24 or 32 pixels.
- Put every command in the menu bar, including those in tool bars and context menus.
- Name the action on dialog buttons, such as "Delete" and "Cancel". Do not use "Yes" and "No".
- Keep disk, network, child-process and other long work off the GUI thread.
- Do not change the AppId or AppUserModelID in `installer/app.ps1`.
- Check names in `include/titania` before using them. Do not invent functions, glyphs or CMake options.
- Do not edit titania-ui's fetched source in `build/_deps`.
- Do not suppress a style finding or weaken a test to make it pass. Ask first.
- Work is finished when the build succeeds and every `ctest` test passes, including `app.smoke` and `style.check`.
```

The style check covers the palette, style, style sheet, color literal and Yes/No rules. Check the rest yourself.

### Names to review

The library uses the Titania name: About shows "Part of Titania", settings are stored under `Titania`, the new-app script creates IDs such as `Titania.ExampleTool`, and Setup lists the publisher as Titania. To use another name, work from your own copy of this repository and point `TITANIA_UI_REPOSITORY` at it. Choose the AppUserModelID before the first release, because changing it later breaks taskbar pins.

## Build and test

```powershell
. D:\titania\toolchain\Enter-Toolchain.ps1
cmake --preset windows-msvc-release
cmake --build --preset windows-msvc-release
ctest --preset windows-msvc-release
```

Release a change by committing, tagging `vX.Y.Z`, and raising the tag in each app when it adopts the change. titania-ui is released under [the Unlicense](LICENSE). Qt is used under LGPL-3.0, Qt Advanced Docking System under LGPL-2.1.
