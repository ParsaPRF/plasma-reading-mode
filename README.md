# Reading Mode — a night-light widget for KDE Plasma 6

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Plasma 6.8+](https://img.shields.io/badge/KDE%20Plasma-6.8%2B-1d99f3.svg)](https://kde.org/plasma-desktop/)
[![Platform: Wayland & X11](https://img.shields.io/badge/session-Wayland%20%26%20X11-success.svg)](#requirements)

A tiny panel widget that warms up your screen in one click, so long reading
sessions do not wreck your eyes.

It does **not** reinvent night light: it drives the one already built into KWin.
That means no extra daemon, no root, no config hacks — and the tint survives
reboots and shows up in *System Settings* like any other night-light change.

![The widget in a Plasma panel](screenshots/panel.png)

<p align="center">
  <img src="screenshots/widget-on.png" alt="Widget on — warm moon" width="120">
  <img src="screenshots/widget-off.png" alt="Widget off — neutral moon" width="120">
</p>

<p align="center"><em>Orange moon = warming your screen · white moon = neutral</em></p>

## Features

- **One click to toggle** the night light from the panel.
- **Scroll to adjust warmth** — 200 K per step, 2500 K → 6500 K.
- **Right-click menu** — *Turn On/Off*, *Warmer*, *Cooler*, two presets and a
  shortcut to the Night Light settings page.
- **Remembers your setting.** Everything is stored in `kwinrc`, so the tint
  comes back after a reboot and stays in sync with *System Settings → Display &
  Monitor → Night Light*.
- **Instant feedback.** The moon flips colour the moment you click; the helper
  confirms the real state right after.
- **Zero background process.** The widget shells out to a small script only when
  you interact with it, plus one cheap status poll every 10 seconds.
- **Works on Wayland and X11.** No `redshift`, no `gammastep`, no X11-only tricks.
- **Self-contained icon**, so it looks right even on icon themes that ship no
  moon glyph.

## Requirements

| | |
|---|---|
| KDE Plasma | **6.8 or newer** (needs the `org.kde.KWin.NightLight` D-Bus interface) |
| Session | Wayland or X11 |
| Tools | `kpackagetool6`, `busctl` (systemd), `kreadconfig6` / `kwriteconfig6` |

> On Plasma 6.0–6.7 the night-light D-Bus interface was named `ColorCorrect`
> and has no equivalent here. Support for those versions is not planned — the
> service layout changed in 6.8.

## Installation

### Option 1 — download the release (no git needed)

```bash
curl -LO https://github.com/ParsaPRF/plasma-reading-mode/releases/latest/download/org.parsa.readingmode.plasmoid
kpackagetool6 --type Plasma/Applet --install org.parsa.readingmode.plasmoid
```

To upgrade later, run the same download and:

```bash
kpackagetool6 --type Plasma/Applet --upgrade org.parsa.readingmode.plasmoid
```

### Option 2 — clone and run the installer

```bash
git clone https://github.com/ParsaPRF/plasma-reading-mode.git
cd plasma-reading-mode
./install.sh                # widget only
./install.sh --with-cli     # widget + `reading-mode` command in ~/.local/bin
```

### Then add the widget

1. Right-click your panel → **Enter Edit Mode**
2. **Add Widgets…** → search for **Reading Mode** → drag it in.

If it does not show up, restart the shell once:

```bash
systemctl --user restart plasma-plasmashell
```

> **Note:** after adding, the widget lands at the far right of the panel. To move
> it next to your other icons, drag it while *Edit Mode* is on, or edit
> `AppletOrder` in `~/.config/plasma-org.kde.plasma.desktop-appletsrc`.

## Usage

| Action | What happens |
|---|---|
| **Click** the moon | Toggle the night light on/off |
| **Scroll** on the moon | Warmer (down) / cooler (up) by 200 K |
| **Click** → popup | *Warmer*, *Cooler*, *Turn On/Off* |

Default warmth is **4000 K**, which is noticeably warmer than a 6500 K neutral
screen without turning everything orange. 3400–3800 K is pleasant for late-night
reading; 2500 K is the extreme end.

## Command line

`install.sh --with-cli` puts `reading-mode` in `~/.local/bin`. You can also call
the script straight from the installed package:

```bash
~/.local/share/plasma/plasmoids/org.parsa.readingmode/contents/scripts/reading-mode.sh status
```

```text
reading-mode.sh on [TEMP]    turn on, optionally at TEMP kelvin (2500-6500, default 4000)
reading-mode.sh off          turn off
reading-mode.sh toggle       flip between on and off
reading-mode.sh temp +200    change the stored warmth (applied immediately if on)
reading-mode.sh status       print "on <temp>" or "off <temp>"
reading-mode.sh current      print the colour temperature currently on screen
reading-mode.sh help         show usage
```

Examples:

```bash
reading-mode on 3400     # warm, good for reading at night
reading-mode temp -300   # step down from the stored value
reading-mode status      # -> on 3700
```

## How it works

KWin exposes night light over D-Bus as `org.kde.KWin.NightLight`, but its
`preview` method is temporary — it fades back to neutral after about ten seconds,
so it cannot be used for a persistent setting. The real settings live in
`~/.config/kwinrc`:

```ini
[NightColor]
Active=true
Mode=0
DayTemperature=6500
NightTemperature=4000
```

KWin only picks those values up when the `nightlight` plugin is reloaded, so the
helper writes the config and then reloads the plugin through
`org.kde.KWin.Plugins`:

```bash
kwriteconfig6 --file kwinrc --group NightColor --key NightTemperature 4000
busctl --user call org.kde.KWin /Plugins org.kde.KWin.Plugins UnloadPlugin s nightlight
busctl --user call org.kde.KWin /Plugins org.kde.KWin.Plugins LoadPlugin s nightlight
```

The result is immediate *and* persistent, without restarting KWin. The widget
just runs `reading-mode.sh` and parses its one-line output.

### Turning it off takes two steps

Unloading the plugin does **not** reset the colour transformation KWin already
applied to the output — the plugin is destroyed, the transform stays, and the
screen keeps the tint even though `enabled` reports `false`. That is why
`reading-mode.sh off` first pushes a neutral 6500 K through the normal apply
path (which overwrites the stale transformation) and only then switches the
plugin off:

```text
off  =  apply 6500 K   ->   Active=false + reload
```

Your chosen warmth is kept separately in `~/.config/reading-mode/reading-mode.conf`,
so turning the light off never loses it.

## Uninstall

```bash
kpackagetool6 --type Plasma/Applet --remove org.parsa.readingmode
```

Or, from a clone:

```bash
./uninstall.sh
```

The widget never touches your `kwinrc` settings on its own — if you want the
neutral screen back afterwards:

```bash
kwriteconfig6 --file kwinrc --group NightColor --key Active false
systemctl --user restart plasma-plasmashell
```

## Project layout

```text
.
├── metadata.json              # Plasma package manifest
├── contents/
│   ├── ui/main.qml            # the widget
│   ├── scripts/reading-mode.sh# the D-Bus/config helper
│   └── icons/moon-fill.svg    # Phosphor moon icon (MIT)
├── install.sh                 # install / upgrade
├── uninstall.sh
├── package.sh                 # builds dist/*.plasmoid
└── screenshots/
```

## Troubleshooting

**The widget is invisible after adding it.**
Restart the shell: `systemctl --user restart plasma-plasmashell`. Plasma caches
applet QML, so a freshly installed widget usually needs one restart.

**A click seems to do nothing.**
Click the moon again, or use the right-click menu → *Turn On/Off*. The widget
deliberately has no popup: on Plasma, a panel applet popup would take the first
click for itself and swallow the ones after it, which is exactly the bug fixed in
1.1.0. If it still misbehaves, run the helper directly and check the output:

```bash
~/.local/share/plasma/plasmoids/org.parsa.readingmode/contents/scripts/reading-mode.sh toggle
```

**The moon stays grey / does not respond.**
Check that the helper can see the night light:

```bash
reading-mode status   # or run the script from the package
```

If it says *unavailable*, your Plasma is older than 6.8.

**The tint disagrees with System Settings.**
Both write the same `kwinrc` keys, so they cannot drift. If you change the setting
in System Settings, the widget catches up within 10 seconds.

**Changing the temperature does nothing.**
Reload the plugin manually to see whether KWin accepts the change:

```bash
~/.local/share/plasma/plasmoids/org.parsa.readingmode/contents/scripts/reading-mode.sh on 3400
```

## Credits

- Moon icon: [Phosphor Icons](https://phosphoricons.com) — MIT.
- The night-light plumbing relies on KWin's `nightlight` plugin and its D-Bus
  interface, both part of [KDE Plasma](https://kde.org/plasma-desktop/).

## License

[MIT](LICENSE)