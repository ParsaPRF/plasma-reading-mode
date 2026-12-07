#!/usr/bin/env bash
# reading-mode — control KWin's Night Light from the command line.
#
# Part of the "Reading Mode" Plasma 6 widget.
# https://github.com/ParsaPRF/plasma-reading-mode
#
# Uses KWin's own Night Light (org.kde.KWin.NightLight over D-Bus), so it needs
# no root, starts no daemon, and survives reboots: the setting lives in kwinrc.
#
#   reading-mode.sh on [TEMP]   turn on (default 4000 K, range 2500-6500)
#   reading-mode.sh off         turn off
#   reading-mode.sh toggle      flip
#   reading-mode.sh temp +200   change the stored warmth
#   reading-mode.sh status      prints "on 4000" or "off 4000"
#   reading-mode.sh current     the colour temperature actually on screen

set -uo pipefail

PLUGIN="nightlight"
SERVICE="org.kde.KWin.NightLight"
OBJECT="/org/kde/KWin/NightLight"
IFACE="org.kde.KWin.NightLight"

DEFAULT_TEMP=4000
CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/reading-mode"
CONF_FILE="$CONF_DIR/reading-mode.conf"
MIN_TEMP=2500
MAX_TEMP=6500
DAY_TEMP=6500

die() { printf 'reading-mode: %s\n' "$*" >&2; exit 1; }
say() { printf '%s\n' "$*"; }

# Pull one property out of the D-Bus interface ("u 4000" -> "4000").
prop() {
    busctl --user get-property "$SERVICE" "$OBJECT" "$IFACE" "$1" 2>/dev/null \
        | awk 'NR==1 { print $2 }'
}

rc_get() { kreadconfig6 --file kwinrc --group NightColor --key "$1" 2>/dev/null; }
rc_set() {
    kwriteconfig6 --file kwinrc --group NightColor --key "$1" "$2" 2>/dev/null \
        || die "could not write kwinrc"
}

call() { # call METHOD [ARGS...]
    local method="$1"; shift
    if command -v busctl >/dev/null 2>&1; then
        busctl --user call org.kde.KWin /Plugins org.kde.KWin.Plugins "$method" s "$PLUGIN" 2>/dev/null
    else
        qdbus6 org.kde.KWin /Plugins "org.kde.KWin.Plugins.$method" "$PLUGIN" 2>/dev/null
    fi
}

plugin_available() {
    busctl --user get-property org.kde.KWin /Plugins org.kde.KWin.Plugins AvailablePlugins 2>/dev/null \
        | grep -qw "$PLUGIN"
}

# KWin only re-reads the Night Light settings when the plugin is reloaded.
reload_plugin() {
    call UnloadPlugin
    local i=0 out=""
    while [ "$i" -lt 6 ]; do
        out=$(call LoadPlugin)
        case "$out" in true|*"b true"*) return 0 ;; esac
        i=$((i + 1))
        sleep 0.3
    done
    die "could not reload KWin's $PLUGIN plugin"
}

require() {
    command -v busctl >/dev/null 2>&1 || die "busctl not found (systemd is required)"
    plugin_available || die "KWin night light is unavailable — KDE Plasma 6.8 or newer is required"
}

clamp() {
    local n="$1"
    case "$n" in ''|*[!0-9]*) die "invalid temperature: '$n' (expected $MIN_TEMP-$MAX_TEMP)" ;; esac
    n=$((10#$n))
    [ "$n" -lt "$MIN_TEMP" ] && n=$MIN_TEMP
    [ "$n" -gt "$MAX_TEMP" ] && n=$MAX_TEMP
    printf '%s' "$n"
}

# The stored preference lives in our own file: turning the light off has to
# write 6500 into NightTemperature, which must not clobber the user's choice.
load_pref() {
    local t=""
    if [ -r "$CONF_FILE" ]; then
        t=$(sed -n 's/^TEMPERATURE=\([0-9][0-9]*\)$/\1/p' "$CONF_FILE" | tail -n1)
    fi
    if [ -n "$t" ]; then printf '%s' "$t"; else printf '%s' "$DEFAULT_TEMP"; fi
}

save_pref() {
    mkdir -p "$CONF_DIR" 2>/dev/null || return 0
    printf 'TEMPERATURE=%s\n' "$1" > "$CONF_FILE" 2>/dev/null || true
}

is_on() {
    local e
    e=$(prop enabled)
    case "$e" in
        true)  return 0 ;;
        false) return 1 ;;
    esac
    case "$(rc_get Active)" in true|1) return 0 ;; *) return 1 ;; esac
}

# Write "warm the screen to TEMP" into kwinrc and make KWin apply it.
apply_temp() { # apply_temp KELVIN
    rc_set Mode 0
    rc_set DayTemperature "$DAY_TEMP"
    rc_set NightTemperature "$1"
    rc_set Active true
    reload_plugin
}

turn_on() {
    require
    local t
    t=$(clamp "${1:-$(load_pref)}")
    save_pref "$t"
    apply_temp "$t"
    [ "$(prop enabled)" = "true" ] || die "night light did not turn on"
    say "on $t"
}

turn_off() {
    require
    # KWin does not reset the colour transformation of an output when the night
    # light plugin is unloaded, so simply setting Active=false leaves the last
    # tint on screen. Push a neutral temperature through the normal "apply"
    # path first — that overwrites the stale transformation — and only then
    # switch the plugin off for good.
    apply_temp "$DAY_TEMP"
    sleep 0.2
    rc_set Active false
    reload_plugin
    [ "$(prop enabled)" = "false" ] || die "night light did not turn off"
    say "off $(load_pref)"
}

toggle() { if is_on; then turn_off; else turn_on; fi; }

show_status() {
    if plugin_available && is_on; then
        local t
        t=$(prop currentTemperature)
        case "$t" in ''|*[!0-9]*) t=$(load_pref) ;; esac
        say "on $t"
    else
        say "off $(load_pref)"
    fi
}

adjust_temp() {
    local delta="${1:-}" cur new
    case "$delta" in ''|*[!0-9+-]*) die "invalid step: '$delta' (e.g. +200 or -200)" ;; esac
    case "$delta" in +*|-*) ;; *) delta="+$delta" ;; esac
    cur=$(load_pref)
    new=$(clamp "$(( cur + delta ))")
    save_pref "$new"
    if is_on; then apply_temp "$new"; fi
    say "temp $new"
}

usage() {
    cat <<'EOF'
reading-mode.sh — Reading Mode (KWin Night Light)

  on [TEMP]    turn on, optionally at TEMP kelvin (2500-6500, default 4000)
  off          turn off
  toggle       flip between on and off
  temp +200    change the stored warmth (applied immediately if on)
  status       print "on <temp>" or "off <temp>"
  current      print the colour temperature currently on screen
  help         this text
EOF
}

case "${1:-status}" in
    on)       shift; turn_on "${1:-}" ;;
    off)      turn_off ;;
    toggle|t) toggle ;;
    status)   show_status ;;
    temp)     shift; adjust_temp "${1:-}" ;;
    current)  say "$(prop currentTemperature)" ;;
    help|-h|--help) usage ;;
    *)        usage; exit 2 ;;
esac
