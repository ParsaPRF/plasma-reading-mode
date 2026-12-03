#!/usr/bin/env bash
# Install (or upgrade) the Reading Mode widget and, optionally, its CLI.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
package_id="org.parsa.readingmode"
cli_dir="${XDG_BIN_HOME:-$HOME/.local/bin}"

die() { printf 'error: %s\n' "$*" >&2; exit 1; }

command -v kpackagetool6 >/dev/null 2>&1 \
    || die "kpackagetool6 not found — install the KDE Plasma development tools"

plasma_major=$(plasmashell --version 2>/dev/null | grep -oE '[0-9]+' | head -1 || true)
if [ -n "${plasma_major:-}" ] && [ "$plasma_major" -lt 6 ]; then
    die "KDE Plasma 6 or newer is required (found ${plasma_major})"
fi

if kpackagetool6 --type Plasma/Applet --list 2>/dev/null | grep -qx "$package_id"; then
    echo "Upgrading $package_id…"
    kpackagetool6 --type Plasma/Applet --upgrade "$here" >/dev/null
else
    echo "Installing $package_id…"
    kpackagetool6 --type Plasma/Applet --install "$here" >/dev/null
fi

if [ "${1:-}" = "--with-cli" ]; then
    mkdir -p "$cli_dir"
    install -m 755 "$here/contents/scripts/reading-mode.sh" "$cli_dir/reading-mode"
    echo "CLI installed: $cli_dir/reading-mode"
fi

cat <<'MSG'

Done. To add the widget:
  1. Right-click your panel → "Enter Edit Mode"
  2. "Add Widgets…" → search for "Reading Mode"

If the widget does not appear, restart the shell once:
  systemctl --user restart plasma-plasmashell
MSG
