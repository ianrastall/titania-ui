# Titania style standard

Version 1.0 · 4 December 2026

Binding for every Titania app. `titania-ui` implements the values below; apps consume them and do not restate them. Section 10 lists the rules the build enforces.

## 1. Character

Titania apps are quiet, dark desktop instruments. The content (table, board, document, timeline) holds the attention, and the chrome stays neutral. Color marks only selection, focus, the primary action and meaningful status. Windows behavior is kept: native menus, keyboard access, title bars, snapping, high-DPI scaling and taskbar pinning.

## 2. Theme

`titania::initialize` applies the Fusion style with Qt's dark color scheme, which also gives Windows 11 a dark title bar, and this palette:

| Role | Value | Use |
| --- | --- | --- |
| Window | `#222528` | Window and pane background |
| Base | `#1B1E21` | Tables, lists, editors |
| AlternateBase | `#212528` | Alternating table rows |
| Button | `#2D3135` | Buttons, headers, tool tips |
| Text, WindowText, ButtonText | `#E6E8E9` | Primary text |
| PlaceholderText | `#A2ABB1` | Placeholders and secondary captions |
| Disabled text | `#828B92` | Disabled text in every role |
| Highlight | Accent, darkened until white text reaches 4.5:1 | Selection |
| HighlightedText | `#FFFFFF` | Text on selection |
| Link | Accent, lightened until it reaches 4.5:1 on Base | Links |
| Accent | Same as Highlight | Focus and primary actions |
| Error | `#FF99A4` | Field errors and failed status |
| Warning | `#FCE100` | Caution status |
| Success | `#6CCB5F` | Completed status |

Status colors mark icons and short captions only, never backgrounds.

The theme is dark only. Content palettes (board squares, chart series, syntax colors) belong to the content and are defined once in `titania-ui` when two apps share them.

### Accent

Every app defaults to the Windows accent color. **File > Settings > Appearance > Accent color** uses the shared `titania::AccentColorSetting` widget: **Use Windows accent color** (default), **Custom color** with a **Choose color…** button, and **Reset to Windows accent**. The choice is stored per app and applies immediately.

## 3. Typography and icons

- Text uses the Windows UI font that Qt selects (Segoe UI Variable or Segoe UI) at the system size. Headings in settings and empty states are the same family at 1.25× and semibold. Fixed-width content (notation, code, logs) uses Cascadia Mono, falling back to Consolas.
- Command icons are Segoe Fluent Icons glyphs from `titania::fluentIcon`, drawn in the text color, with the disabled color for disabled actions. There are no emoji, mixed icon sets or bitmap command icons.

## 4. Spacing and dimensions

All spacing is on a 4 px grid: 4, 8, 12, 16, 24, 32. Layout margins are 12 within panes and 24 in settings and dialogs. Spacing between related controls is 8, and between groups 16. Default main window size is 1280 × 800, centred on first run, restored afterwards. Minimum size is 800 × 500.

## 5. Window anatomy

From top to bottom: native title bar, menu bar, optional tool bar (icons with tool tips, only for frequent commands), content, status bar. Multi-pane windows dock panes with Qt Advanced Docking System, styled by `titania::styleDockManager`. Every pane can be closed and reopened from **View**. Geometry and dock state persist per window.

## 6. Commands, menus and shortcuts

Every app with more than one task has a menu bar. Menus appear in this order, omitting any that would be empty: **File**, **Edit**, **View**, domain menus named after the content, **Window** (multi-window apps), **Tools**, **Help**.

| Menu | Fixed items, in this order, when the app supports them |
| --- | --- |
| File | New, Open…, Open recent ▸, separator, Save, Save as…, separator, Import…, Export…, separator, Settings (Ctrl+,), separator, Exit |
| Edit | Undo, Redo, separator, Cut, Copy, Paste, Delete, separator, Select all, separator, Find…, Replace… |
| View | Pane toggles, separator, zoom, separator, Full screen (F11) |
| Help | Documentation, separator, About *App* |

- A command ends in "…" when it needs further input before it acts.
- Every tool-bar, context-menu and shortcut command also appears in the menu bar with the same label and shortcut. A context menu never holds the only route to a function.
- Standard shortcuts are reserved for their standard commands: Ctrl+N, Ctrl+O, Ctrl+S, Ctrl+Shift+S, Ctrl+W, Ctrl+Z, Ctrl+Y, Ctrl+X/C/V, Ctrl+A, Ctrl+F, Ctrl+H, F5, Ctrl+, (Settings), F1, F11.
- Enter in a text field never starts an expensive or destructive task. Escape closes the nearest transient UI; it never stops a running operation.

## 7. Feedback, progress and dialogs

| Situation | Presentation |
| --- | --- |
| Invalid field value | Caption under the field in the error color when focus leaves it. The entered value is kept. |
| Recoverable issue, missing tool, offline | A message strip at the top of the affected pane with a one-line title and message. |
| A decision that blocks continuing, or an irreversible action | A dialog |
| Success | Brief text in the status bar or result area. No dialog and no focus change. |
| Background operation | Progress in the region that started it, a one-line summary in the status bar, and a Jobs pane when jobs can overlap. |

- Dialog titles state the decision ("Delete 3 games?"). The primary button names the action ("Delete"), and the other is "Cancel". Never "Yes" and "No".
- Destructive dialogs default to Cancel.
- Errors say what failed, what is affected and what to do next. Technical detail goes in a copyable **Details** section.
- Determinate progress only when a real total is known. Otherwise show the current phase in text. No timer-driven or invented progress.
- Job states use exactly: **Queued**, **Running**, **Cancelling**, **Completed**, **Cancelled**, **Failed**, and **Paused** only when resuming is possible. Partial success is stated ("Completed with 3 skipped files").
- The working area is never dimmed or covered while work runs.

## 8. Settings

Settings opens from **File > Settings** (Ctrl+,) as one non-modal window titled `Settings - App`, brought forward if already open. Content is one scrolling column, margin 24, maximum width 640. The first section is **Appearance** with the accent setting. Changes apply immediately and persist; there is no Save or Apply button.

## 9. Copy

Plain and functional: no slogans, taglines or promotional blurbs. Use the same words for the same things.

| Term | Meaning |
| --- | --- |
| Open | Work with an existing document or item |
| Import | Bring external content into a collection or model |
| Save | Persist the current native document or state |
| Export | Produce another format or an external copy |
| Remove | Detach from a list; say whether the file remains |
| Delete | Delete the underlying object or file |
| Clear | Empty a field, filter or transient list |
| Reset | Restore a named setting to its default |
| Cancel | Abandon a pending interaction or ask an operation to stop |

**Help > About App** shows the product name, "Part of Titania", the version and the license.

## 10. Enforcement

`titania-ui/tools/Test-TitaniaStyle.ps1` runs as the `style.check` CTest entry over each app's `app` and `viewmodels` sources. Suppress a finding only with a trailing `// titania-style: allow TITnnn <reason>` comment on the same line.

| Rule | Rejects |
| --- | --- |
| TIT001 | `setPalette(` in app code. The palette belongs to `titania-ui`. |
| TIT002 | `setStyle(` and `QStyleFactory`. The style belongs to `titania-ui`. |
| TIT003 | Color literals: `QColor(` with numbers or a string, `#rgb`-style hex strings and `Qt::` named colors |
| TIT004 | `setStyleSheet(` in app code |
| TIT005 | `QMessageBox::Yes` and `QMessageBox::No` buttons |
