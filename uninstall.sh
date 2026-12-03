#!/usr/bin/env bash
# Remove the Reading Mode widget, its settings and (optionally) its CLI.
set -euo pipefail

package_id="org.parsa.readingmode"
cli_dir="${XDG_BIN_HOME:-$HOME/.local/bin}"

if command -v kpackagetool6 >/dev/null 2>&1; then
    kpackagetool6 --type Plasma/Applet --remove "$package_id" 2>/dev/null \
        && echo "Removed $package_id" || echo "$package_id was not installed"
fi

rm -f "$cli_dir/reading-mode"

# Turn the screen tint off before forgetting the settings.
if command -v kwriteconfig6 >/dev/null 2>&1; then
    kwriteconfig6 --file kwinrc --group NightColor --key Active false
    systemctl --user restart plasma-plasmashell 2>/dev/null || true
fi

echo "Done."
