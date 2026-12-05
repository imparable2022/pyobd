# Accessibility / NVDA audit plan

Branch: `accessibility/nvda-baseline`

## Goal

Make the desktop Qt Quick application usable independently with a keyboard and Windows screen readers, with NVDA as the primary acceptance target, without changing OBD-II transport or diagnostic behavior.

## Compatibility baseline

The project currently declares `PySide6>=6.6,<7`. Phase 1 must therefore use accessibility APIs available in Qt 6.6. Do not depend on `Accessible.announce()` (Qt 6.8+) or `Accessible.labelFor/labelledBy` (Qt 6.10+) unless the minimum PySide6 version is deliberately raised in a separate change.

## Current code audit

All 15 desktop QML files under `pyobd_app/ui` were inventoried.

Current explicit accessibility metadata is extremely sparse: only `Main.qml` contains explicit `Accessible.*` metadata. The main problem is not ordinary Qt Quick Controls themselves, which inherit useful accessibility behavior, but custom visual delegates and canvas/drag-based UI.

High-priority problem areas:
- Diagnostics: code rows are visual Rectangles, not keyboard-focusable semantic rows.
- Freeze Frame: result rows are visual Rectangles with separately rendered labels.
- Readiness: readiness cards and misfire rows are visual items without a single accessible name/state.
- Live Data: selection checkboxes and favorite buttons do not expose sensor/PID context; value, name and unit are separate labels.
- Dashboard: gauges are visual/custom; Canvas has no textual semantic equivalent. Editing position/size relies on DragHandler.
- Graphs / Overview: Canvas content needs textual equivalents and review for keyboard/screen-reader behavior.
- Dialogs and forms: labels, initial focus, return focus after closing, and keyboard order need systematic verification.

## Implementation rules

1. Prefer native Qt Quick Controls for interactive elements.
2. Every custom interactive item must expose an appropriate `Accessible.role`, concise `Accessible.name`, state, focusability and an accessibility action equivalent to its pointer action.
3. Visually fragmented information that represents one logical record should be exposed as one semantic unit; child labels that would cause duplicate speech should be ignored where appropriate.
4. Every user operation must have a keyboard path. Mouse-only drag/resize operations require keyboard alternatives.
5. Dynamic values must remain discoverable as text even when the visual presentation is a Canvas gauge or graph.
6. Disabled controls must remain understandable in context; do not communicate state by color alone.
7. Modal dialogs must receive sensible initial focus and return focus to the invoking control when closed.
8. Search fields, checkboxes, tabs, comboboxes and buttons must have unambiguous names in context.
9. Avoid making large containers focusable merely to inflate tab stops; tab order should remain efficient.
10. Do not change diagnostic protocol logic in accessibility-only commits.

## Acceptance tests

### Keyboard-only
- Launch and reach every major page without a mouse.
- Operate Connect/Disconnect, page navigation, search/filter, diagnostic scan/lookup/clear, Readiness tabs/refresh, Freeze Frame load, Live Data selection/favorites/recording, settings/forms and all dialogs.
- No keyboard traps.
- Visible focus is retained.
- Focus returns predictably after dialogs.

### NVDA / Windows
For each major page, verify:
- page/control names are announced;
- focused controls have useful role/name/state;
- list/grid records are understandable as complete records rather than disconnected text;
- selection/favorite state includes sensor context;
- diagnostics announce code + description + category;
- freeze-frame rows announce PID + sensor + value/unit;
- readiness announces monitor + status;
- misfire rows announce cylinder + result;
- gauges/graphs expose a textual value/summary;
- disabled controls and validation/error/status messages are understandable.

### Regression
- Existing Python unit tests pass.
- Add static QML accessibility checks for critical custom delegates.
- Add a Windows UI smoke test where practical; do not treat static metadata checks as a substitute for a real NVDA run.

## Work order

1. Establish semantic/focus baseline in Diagnostics, Freeze Frame, Readiness and Live Data.
2. Fix dialogs/forms and page-level focus behavior.
3. Add accessible dashboard gauges and keyboard alternatives to drag/resize.
4. Add textual equivalents for graphs and other Canvas content.
5. Audit remaining pages (Overview, Connection, Vehicles, Sessions, Settings, Trace, About).
6. Add regression tests and a repeatable Windows/NVDA validation checklist.
7. Only after validation, prepare a PR back to `main`.
