# Changelog

All notable changes to this project are documented here.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.0] — 2026-12-04

### Fixed

- **Turning the tint off could be ignored.** The panel expands any applet that
  has a full representation as soon as it is clicked, so the first click toggled
  the light and opened the popup, and every following click was swallowed by the
  popup instead of reaching the widget. The applet now keeps itself collapsed
  (`onExpandedChanged`) and each click is handled by the widget itself.
- **Double clicks no longer toggle twice** — presses within 600 ms are ignored.
- **Immediate visual feedback** — the moon changes colour on click instead of
  waiting for the next 10 second status poll.

### Added

- Right-click context menu: *Turn On/Off*, *Warmer*, *Cooler*,
  *Reading preset (3400 K)*, *Evening preset (4000 K)* and
  *Open Night Light settings*.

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

[1.1.0]: https://github.com/ParsaPRF/plasma-reading-mode/releases/tag/v1.1.0
[1.0.0]: https://github.com/ParsaPRF/plasma-reading-mode/releases/tag/v1.0.0