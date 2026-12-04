# __APP_NAME__ architecture

| Target | Links | Responsibility |
| --- | --- | --- |
| `core` | Standard library | Domain model, formats and long-running work |
| `core_c` | `core` | Versioned C ABI (`__APP_NS___c.dll`) for consumers outside this repository |
| `cli` | `core` | `__APP_SLUG__-cli` for headless operations and benchmarks |
| `viewmodels` | `core`, Qt Core and Gui | State, commands and item models |
| `app` | `viewmodels`, `titania::ui`, Qt Widgets | The `__APP_EXE__.exe` desktop app |

Add `services` (Qt Core, child processes and downloads) when the app first needs one. The app's AppUserModelID is `__APP_ID__`. Settings live under `HKCU\Software\Titania\__APP_NAME__`.

## Tests

| Test | Covers |
| --- | --- |
| `core.version` | The Qt-free core |
| `c_abi.version` | The C ABI from a C caller |
| `cli.version` | The CLI reports the project version |
| `viewmodels.main` | The main view model under `QCoreApplication` |
| `app.smoke` | The app starts offscreen, opens Settings and exits |
| `style.check` | `app` and `viewmodels` follow the Titania style rules |
