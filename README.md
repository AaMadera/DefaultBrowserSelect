# DefaultBrowserSelect

A native macOS menu bar utility for quickly switching the system-wide default web browser.

## Requirements

- macOS 13.0 or later
- Swift 5.9 or later

## Development

```bash
swift build
swift test
sh Scripts/bundle-app.sh
open .build/DefaultBrowserSelect.app
```

The implementation baseline is [the 2026-11-21 implementation plan](docs/superpowers/plans/2026-11-21-default-browser-select.md).
Supporting design and research are in [project overview](docs/project_overview.md).

Run the app from the generated `.app` bundle to use Launch at Login; `swift run`
starts the executable without the bundle metadata required by `SMAppService`.
