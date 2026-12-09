# titania-ui

The shared library and tooling for Titania apps: the dark theme and accent, the Settings window, Segoe Fluent command icons, About, docking styles, CMake conventions, the per-user installer, the install check, the style check and the new-app template. It implements [the stack standard](../design-specs/stack.md) and [the style standard](../design-specs/style.md).

## Start an app

```powershell
. D:\titania\toolchain\Enter-Toolchain.ps1
D:\titania\titania-ui\tools\New-TitaniaApp.ps1 -Name 'Example Tool'
```

This creates `D:\titania\example-tool` with `core`, `core_c`, `cli`, `viewmodels`, `app`, the tests, the installer scripts, a monogram icon and a first commit, pinned to the latest titania-ui tag. Building it and running `installer\build.ps1` gives a working `ExampleToolSetup.exe`.

## Use in an existing app

```cmake
include(FetchContent)
set(TITANIA_UI_REPOSITORY "https://github.com/ianrastall/titania-ui.git" CACHE STRING "titania-ui Git repository")
FetchContent_Declare(titania_ui GIT_REPOSITORY "${TITANIA_UI_REPOSITORY}" GIT_TAG v0.7.0 SOURCE_SUBDIR cmake)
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

## Build and test

```powershell
. D:\titania\toolchain\Enter-Toolchain.ps1
cmake --preset windows-msvc-release
cmake --build --preset windows-msvc-release
ctest --preset windows-msvc-release
```

Release a change by committing, tagging `vX.Y.Z`, and raising the tag in each app when it adopts the change. titania-ui is released under [the Unlicense](LICENSE). Qt is used under LGPL-3.0, Qt Advanced Docking System under LGPL-2.1.
