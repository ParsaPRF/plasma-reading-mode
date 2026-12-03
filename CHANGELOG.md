# Changelog

All notable changes to this project are documented here.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] — 2026-12-03

### Added

- Plasma 6 panel widget showing a moon icon: **click** toggles the night light,
  **scroll** changes the colour temperature by 200 K per step.
- Popup with *Warmer*, *Cooler* and *Turn On/Off* controls.
- Bundled `reading-mode.sh` helper (`on`, `off`, `toggle`, `temp`, `status`,
  `current`) that drives KWin's own night light over D-Bus.
- Settings are stored in `kwinrc`, so the tint survives reboots and shows up in
  *System Settings → Display & Monitor → Night Light*.
- `install.sh`, `uninstall.sh` and `package.sh` (builds the `.plasmoid` archive).
- GitHub Actions workflow that attaches the `.plasmoid` archive to every release.

### Fixed

- Panel rendering: `Expanded` is pinned to `false` and the applet size is set
  explicitly, otherwise the shell keeps the applet expanded with no
  `fullRepresentation` to draw and the panel stays empty.

[1.0.0]: https://github.com/ParsaPRF/plasma-reading-mode/releases/tag/v1.0.0