/*
    SPDX-FileCopyrightText: 2026 Amir Parsa Fatholahi <parsa.fatholahi@gmail.com>
    SPDX-License-Identifier: MIT
*/

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    // This widget has no full representation on purpose: it is a one-click
    // toggle, not a popup. Without a popup there is nothing for the panel to
    // "expand" into, so every click reaches the MouseArea below — that is what
    // makes repeated clicks reliable.
    expanded: false
    preferredRepresentation: compactRepresentation

    // Absolute path of the helper shipped inside the package
    // ("file:///home/x/.local/.../contents/scripts/reading-mode.sh" -> "/home/x/...").
    readonly property string helper: {
        const url = Qt.resolvedUrl("../scripts/reading-mode.sh").toString();
        return decodeURIComponent(url.replace(/^file:\/\//, ""));
    }

    readonly property bool active: state.active
    readonly property int temperature: state.temperature
    readonly property color warmColor: "#ffb46b"

    QtObject {
        id: state
        property bool active: false
        property int temperature: 4000
        property bool ready: false
        property int seq: 0
        property real lastAction: 0
    }

    // If anything (the panel, an accessibility action) tries to expand this
    // applet, undo it right away — an open popup would eat the next click.
    onExpandedChanged: {
        if (expanded)
            expanded = false;
    }

    toolTipMainText: i18n("Reading Mode")
    toolTipSubText: {
        if (!state.ready)
            return i18n("Checking…");
        return state.active
            ? i18n("On — %1 K\nClick: turn off · Scroll: adjust warmth", state.temperature)
            : i18n("Off\nClick: turn on · Scroll: adjust warmth");
    }

    // ── panel representation ────────────────────────────────────────────────
    compactRepresentation: Item {
        implicitWidth: Kirigami.Units.iconSizes.smallMedium
        implicitHeight: Kirigami.Units.iconSizes.smallMedium

        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.round(parent.height * 0.82)
            height: width
            source: Qt.resolvedUrl("../icons/moon-fill.svg")
            isMask: true
            color: root.active ? root.warmColor : Kirigami.Theme.textColor
            opacity: state.ready ? 1.0 : 0.45

            Behavior on color {
                ColorAnimation { duration: 140 }
            }
            Behavior on opacity {
                NumberAnimation { duration: 120 }
            }
        }

        MouseArea {
            anchors.fill: parent
            // keep the panel/containment from swallowing presses meant for us
            preventStealing: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            onClicked: root.toggleNow()
            onWheel: function (wheel) {
                if (wheel.angleDelta.y > 0)
                    root.stepNow(-200);
                else if (wheel.angleDelta.y < 0)
                    root.stepNow(200);
            }
        }
    }


    // ── popup ───────────────────────────────────────────────────────────────
    // Plasma requires a full representation: without one the applet stays
    // "expanded" with nothing to show and the panel stays empty. The click
    // handler below pins `expanded` back to false, so this popup never steals
    // the clicks meant to toggle the tint.
    fullRepresentation: PlasmaExtras.Representation {
        Layout.preferredWidth: 240
        Layout.preferredHeight: 190
        Layout.minimumWidth: 200
        Layout.minimumHeight: 170
        collapseMarginsHint: true

        contentItem: ColumnLayout {
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents3.Label {
                Layout.fillWidth: true
                text: i18n("Reading Mode")
                font.bold: true
            }

            PlasmaComponents3.Label {
                Layout.fillWidth: true
                opacity: 0.75
                text: !state.ready
                    ? i18n("Checking…")
                    : (state.active
                        ? i18n("On — %1 K", state.temperature)
                        : i18n("Off — %1 K", state.temperature))
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                PlasmaComponents3.Button {
                    Layout.fillWidth: true
                    text: i18n("Cooler")
                    onClicked: root.stepNow(200)
                }

                PlasmaComponents3.Label {
                    Layout.minimumWidth: Kirigami.Units.gridUnit * 3
                    horizontalAlignment: Text.AlignHCenter
                    text: i18n("%1 K", state.temperature)
                }

                PlasmaComponents3.Button {
                    Layout.fillWidth: true
                    text: i18n("Warmer")
                    onClicked: root.stepNow(-200)
                }
            }

            PlasmaComponents3.Button {
                Layout.fillWidth: true
                text: state.active ? i18n("Turn Off") : i18n("Turn On")
                onClicked: root.toggleNow()
            }

            Item { Layout.fillHeight: true }
        }
    }

    // ── right-click menu ────────────────────────────────────────────────────
    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: root.active ? i18n("Turn Off") : i18n("Turn On")
            icon.name: root.active ? "weather-clear-night" : "weather-clear-night-symbolic"
            onTriggered: root.toggleNow()
        },
        PlasmaCore.Action {
            text: i18n("Warmer (−200 K)")
            enabled: root.temperature > 2500
            onTriggered: root.stepNow(-200)
        },
        PlasmaCore.Action {
            text: i18n("Cooler (+200 K)")
            enabled: root.temperature < 6500
            onTriggered: root.stepNow(200)
        },
        PlasmaCore.Action {
            text: i18n("Reading preset (3400 K)")
            onTriggered: root.setNow(3400)
        },
        PlasmaCore.Action {
            text: i18n("Evening preset (4000 K)")
            onTriggered: root.setNow(4000)
        },
        PlasmaCore.Action {
            text: i18n("Open Night Light settings")
            icon.name: "preferences-system"
            onTriggered: root.openSettings()
        }
    ]

    // ── helper plumbing ─────────────────────────────────────────────────────
    P5Support.DataSource {
        id: runner
        engine: "executable"
        connectedSources: []

        onNewData: function (source, data) {
            runner.disconnectSource(source);
            const out = (data && data["stdout"] ? data["stdout"] : "").trim();
            if (out.length > 0)
                root.consume(out);
        }
    }

    // Every command needs a unique source name, otherwise the engine refuses to
    // run an identical command twice.
    function run(command) {
        state.seq += 1;
        runner.connectSource(command + " " + state.seq);
    }

    function helperCommand(args) {
        // the path is quoted because it may contain spaces
        return "bash '" + root.helper.replace(/'/g, "'\\''") + "' " + args;
    }

    function runHelper(args) {
        run(helperCommand(args));
    }

    function refresh() {
        run(helperCommand("status"));
    }

    function openSettings() {
        state.seq += 1;
        runner.connectSource("systemsettings kcm_nightlight " + state.seq);
    }

    // Ignore a second press that arrives right after the first one: a double
    // click must not toggle the tint twice.
    function claimed() {
        const now = Date.now();
        if (now - state.lastAction < 600)
            return false;
        state.lastAction = now;
        return true;
    }

    // Click: flip the icon immediately, then let the helper confirm.
    function toggleNow() {
        if (!claimed())
            return;
        state.active = !state.active;
        state.ready = true;
        runHelper("toggle");
        refreshTimer.restart();
    }

    function stepNow(delta) {
        if (!claimed())
            return;
        const target = Math.max(2500, Math.min(6500, state.temperature + delta));
        state.temperature = target;
        state.ready = true;
        runHelper("temp " + (delta > 0 ? "+" : "") + delta);
        refreshTimer.restart();
    }

    function setNow(kelvin) {
        if (!claimed())
            return;
        state.temperature = kelvin;
        state.active = true;
        state.ready = true;
        runHelper("on " + kelvin);
        refreshTimer.restart();
    }

    // Accepted helper output: "on <temp>", "off <temp>" or "temp <temp>".
    function consume(out) {
        const parts = out.split(/\s+/);
        if (parts.length === 0)
            return;

        const value = parts.length > 1 ? parseInt(parts[1], 10) : NaN;

        if (parts[0] === "temp") {
            if (!isNaN(value))
                state.temperature = value;
            state.ready = true;
            return;
        }

        state.active = (parts[0] === "on");
        if (!isNaN(value))
            state.temperature = value;
        state.ready = true;
    }

    Component.onCompleted: {
        root.expanded = false;
        refresh();
    }

    Timer {
        id: refreshTimer
        interval: 1200
        repeat: false
        onTriggered: root.refresh()
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
}