# Titania stack standard

Version 1.2 · 9 December 2026

This standard is binding for every Titania desktop application. It is derived from Homebase, whose native core, direct view-model linkage and app-local deployment produced the performance that Jupiter's managed WinUI/C# shell, calling its core across a serialized boundary, did not. Record an exception in the app's `docs/titania-exceptions.md`, with the measurement that justifies it, before relying on it.

## 1. Layers

| Target | Links | Responsibility |
| --- | --- | --- |
| `core` | Standard library and vetted header or static libraries (C++), or vetted crates (Rust) | Domain model, file formats, parsing, indexes, search and every long-running algorithm. Cancellable and thread-aware. C++23, Rust or both (§1.1). |
| `core_c` | `core` | Versioned C ABI for consumers outside the repository. Never used by the app. |
| `cli` | `core` | Headless operations, batch work and benchmarks. Ships in the installer. |
| `services` | `core`, Qt Core | Child processes the user starts or sees (`QProcess`), downloads and other integrations with the outside world. Optional until needed. |
| `viewmodels` | `core`, `services`, Qt Core and Gui | `QObject` state, commands, item models, undo and job orchestration. No widgets. |
| `app` | `viewmodels`, `titania::ui`, Qt Widgets | Windows, panes, dialogs and bindings to view-model state. No domain logic. |
| `tests` | Per layer | Catch2 for C++, a real C caller for the ABI, and an offscreen app smoke test. |

The app calls the core directly through the view models, in the same process: no serialization formats, message passing or handle tables between them. Keep Qt types out of `core`. Convert at the view-model boundary.

A core may run a helper program it ships with as a step of its own work, such as an OCR engine, so a crash in it stays out of the app. The program is installed with the app, found beside the executable, pinned and checked like any other dependency, and run with a time limit, never through a shell. The child processes and downloads the user starts or sees belong in `services`.

### 1.1 Language of the core

The core is written in C++23, in Rust, or in both, chosen per component by what serves it best: existing tested code, a library with no equal in the other language, memory safety in parsers of untrusted files, or a platform API that is easier from one side. Neither language is a ceremony to be kept; a Rust core may contain C or C++ components and a C++ core may contain Rust crates. Do not rewrite working, measured code only to change its language. The app, view models, services and tests of Qt code stay C++.

Where the core contains Rust:

- The repository root holds a Cargo workspace (`Cargo.toml`, committed `Cargo.lock`, `rust-toolchain.toml`) with its crates under `core/`. The crate the C++ side links is a `staticlib` built against the dynamic MSVC runtime, like the C++ targets (no `+crt-static`).
- CMake builds the crates through Cargo as part of the shipped presets (Debug or `--release`, `--locked`, target directory inside `build/`), so configure, build, test and package stay single commands. No separate Cargo step is needed to build the app.
- The C++ side sees one internal header, `core/include/<app>/core.h`, valid C with `extern "C"` guards, wrapped for the view models in C++ RAII types (`core.hpp`). It passes `#[repr(C)]` structs, opaque pointers to Rust objects, borrowed pointer-and-length views, caller-owned output buffers and callbacks with `void* user_data`. Bulk data (pixels, text) is written into memory the caller owns. Each object is freed by its own destroy function on the side that allocated it.
- This internal interface is not exported, not versioned and changes freely with the code. `core_c` remains the versioned ABI for other programs (§4) and may be a Rust `cdylib` over the same crates.
- No panic crosses into C++: every `extern "C"` function runs its body under `catch_unwind` and returns an error status with a message. Release builds keep `panic = "unwind"`.
- `cli` may be a Rust binary over the core crates.

## 2. Versions and platform

| Component | Pin |
| --- | --- |
| Compiler | MSVC 14.52 (19.52), x64, `/std:c++23 /permissive- /Zc:__cplusplus /utf-8 /W4`. `core` and `core_c` build with warnings as errors. |
| Rust | Stable, pinned per repository by `rust-toolchain.toml` with `clippy` and `rustfmt`, target `x86_64-pc-windows-msvc`, linked by the MSVC 14.52 toolchain. `cargo clippy --all-targets -- -D warnings` and `cargo fmt --check` are its warnings as errors. Installed with rustup. |
| Qt | 6.12.x for MSVC, Widgets. Add modules only when used. |
| CMake and Ninja | CMake 3.28 or later (the toolchain carries 4.4.3), Ninja generator, shipped presets |
| Packages | vcpkg manifest with a pinned `builtin-baseline`. Header-only or small libraries may be vendored under `third_party/` with their license and pinned commit. Rust crates are pinned by `Cargo.lock` and listed with their licenses in `THIRD_PARTY.md`. |
| Tests | Catch2 3; Rust's built-in tests for Rust crates |
| Installer | Inno Setup 6 |
| Platform | Windows 10 1809 or later and Windows 11, x64 |

`D:\titania\toolchain\Enter-Toolchain.ps1` activates exactly this toolchain in a PowerShell session. Apps verify the compiler with `TITANIA_REQUIRE_MSVC_1452` and refuse a Qt kit outside 6.12.

## 3. Performance rules

- **Measure.** Each app keeps a CLI benchmark or timed command for its heavy paths, records Release timings, corpus and thread count in `HANDOFF.md`, and compares before and after any change to those paths. Correctness is checked by byte-identical or otherwise exact outputs, not by spot checks.
- **GUI thread.** Nothing that touches disk, the network, a child process or a data set of unbounded size runs on the GUI thread. Budget work there in frames, not seconds.
- **Large text.** Prepare text and detect duplicates on a worker. Populate a text tab when first shown. Insert large documents in bounded batches and yield between them so input and painting can run.
- **Large data.** Tables and lists use a `QAbstractItemModel` that reads bounded pages on demand. Never create a `QObject`, widget or `QStandardItem` per row of a large data set. Sorting and filtering run in `core` on worker threads and hand the view model an order, not copies.
- **Threads.** `core` uses `std::jthread` and `std::stop_token` (in Rust, owned or scoped threads with a shared cancellation flag) for cancellation and an ordered-job pattern where output order matters. Batches amortize synchronization. Progress callbacks are cheap and rate-limited; view models re-emit them on the GUI thread with queued connections.
- **I/O.** Read in large blocks or memory-map. Write to a sibling temporary path and publish with a rename only after every file closes successfully.
- **Allocation.** Reuse buffers on hot paths. Avoid `std::ostream` and locale-aware formatting in loops (`std::to_chars` and direct buffer writes instead). Keep `QString` out of the core.
- **Startup.** The first window appears before any data loads. Open recent state lazily.

## 4. C ABI

- One public header, `core_c/include/<app>_c.h`, valid C99 with `extern "C"` guards and an `<APP>_API` / `<APP>_CALL` export pair. The DLL hides every other symbol.
- Every function returns a fixed-width `int32_t` status. `0` is success; codes never change meaning.
- Strings are UTF-8. Output strings use caller-owned buffers with a `required` size query (pass `NULL` and `0`). Pointers into library memory are valid only until the next call on that thread, and the header says so.
- `<app>_last_error()` returns the thread's most recent error message.
- Objects are opaque handles with matching `create` and `destroy` functions. Callbacks receive a `void* user_data`.
- No exceptions, panics, C++ or Rust types or allocator ownership cross the boundary. Every exported function is `noexcept` (in Rust, wrapped in `catch_unwind`) and catches internally.
- `<app>_get_abi_version` reports an integer that increases on any incompatible change. The test suite calls the ABI from a C translation unit.

## 5. Interface integration

- `main` calls `titania::prepareProcess` before constructing `QApplication` and `titania::initialize` after. These set the AppUserModelID, names, icon, the dark Fusion theme and the accent.
- Settings use `QSettings` under organization `Titania` and the app name (`HKCU\Software\Titania\<App>`). Use the shared Qt Core target `titania::settings` for ordered background reads and writes. Update controls from in-memory settings, queue related key changes as one request, and wait asynchronously for the final layout write before allowing normal close. Shared theme initialization may read the local accent values before the first frame. Read other persistent state on workers. User data lives under `QStandardPaths::AppLocalDataLocation` or a location the user chose. Setup and uninstall preserve settings and user data.
- Windows and panes restore geometry and dock state. Multi-pane apps use Qt Advanced Docking System through `titania::ui_docking`.
- Follow `design-specs/style.md` for everything visible.

## 6. Build

- The repository has `CMakePresets.json` with `windows-msvc-debug` and `windows-msvc-release` configure, build and test presets. `CMakeUserPresets.json` is ignored.
- Apps fetch `titania-ui` with `FetchContent` at a pinned tag from https://github.com/ianrastall/titania-ui, so each app's repository builds on its own. Set `FETCHCONTENT_SOURCE_DIR_TITANIA_UI` in a user preset to develop both at once.
- The `project()` version is the single source of the release version. The core reports it through `version()`, the CLI's `--version`, the C ABI and the executable's version resource. A Cargo workspace's `version` matches it, and a test fails when they differ.

## 7. Deployment

- `installer\build.ps1` builds the Release preset's output into `<App>Setup.exe` in the repository root through `titania-ui/tools/Build-TitaniaInstaller.ps1`.
- The payload is the app, its CLI and DLLs, the Qt runtime from `windeployqt` (no translations, no software OpenGL, no TLS or network-information plugins unless used), the MSVC runtime DLLs copied app-local, and a `licenses` folder.
- Setup installs per user without elevation, by default under `%LOCALAPPDATA%\Programs\<App>`. An app may name a preferred folder (`-PreferredDir`), used when its drive exists; Homebase prefers `D:\Homebase`. Setup creates `Start\<App>` with the app's AppUserModelID, offers to launch, closes a running copy before upgrading, and never deletes settings or user data. An app that opens files names their extensions (`-FileTypes`): Setup lists it under Open with and in Default apps for each, never makes it the default, and removes the entries on uninstall.
- The `AppId` GUID and the AppUserModelID are chosen once at scaffold time and never change.
- `titania-ui/tools/Test-TitaniaInstall.ps1` installs into a temporary folder, checks the Start shortcut target and AppUserModelID, runs the installed app's smoke test with the Qt SDK removed from `PATH`, and uninstalls. It refuses to run when the app is already installed.

## 8. Verification

Each app's CTest suite includes at least:

| Test | Proves |
| --- | --- |
| `core.*` | The Qt-free core, with Catch2, and `cargo test` for Rust crates |
| `core.lint` | Clippy and rustfmt pass (when the core has Rust) |
| `c_abi.*` | The ABI from a real C caller |
| `cli.version` | The CLI runs and reports the project version |
| `viewmodels.*` | View models under `QCoreApplication` |
| `app.smoke` | The app starts, builds its windows and exits under the offscreen platform |
| `style.check` | The app does not bypass the shared look |

Before release: both presets pass, the installer builds, `Test-TitaniaInstall.ps1` passes, and performance numbers for the release are recorded.

## 9. Why this stack

Jupiter crossed a protobuf C ABI between a C# UI and a Rust core on every interaction, carried a managed runtime, and needed a separate visual library for WinUI. Titania keeps everything native and in one process: Qt Widgets in C++ from the view models to the pixel, and a core the view models call directly. The C ABI for other programs remains, at the edge.

Version 1.0 also required the core to be C++. Version 1.1 lifts that: what Titania set out to remove was the managed shell and the serialized boundary, not a language, and Rust can bring tested code and memory safety to the parsers of untrusted files that many of these apps are built around. The cost, a second compiler in the build, is paid only by an app whose core uses it.
