import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Neon HUD: a live core-telemetry readout for the bar, with a keyboard-driven
// console panel behind it. All values come from the sibling `hud-telemetry`
// script, are clamped to sane ranges on the way in, and are only ever rendered
// as plain text.
Panel {
  id: panel
  moduleName: "sri.hud"
  ipcTarget: "sri.hud"
  manageIpc: false

  readonly property string helper: String(Qt.resolvedUrl("hud-telemetry")).replace(/^file:\/\//, "")
  readonly property bool vertical: bar ? bar.vertical : false
  readonly property color foreground: bar ? bar.foreground : Commons.Color.foreground
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family
  // Cyan rail from the theme accent, magenta pulse from the bar's "attention"
  // colour, so the HUD follows whatever theme is applied.
  readonly property color neon: Commons.Color.accent
  readonly property color pulse: bar ? bar.urgent : Commons.Color.urgent

  property int cpu: 0
  property int temp: 0
  property int mem: 0
  property real memUsed: 0
  property real memTotal: 0
  property int disk: 0
  property int diskUsed: 0
  property int diskTotal: 0
  property int uptime: 0
  property string kernel: ""
  property bool online: false
  property var history: []

  // Whole-stack switch: theme, GTK/icon theme, Plymouth + SDDM login, Limine.
  readonly property string modeHelper: String(Qt.resolvedUrl("neon-mode")).replace(/^file:\/\//, "")
  property bool modeEnabled: true
  property bool modeBusy: false
  property string modeBoot: ""
  property string modeMessage: ""

  readonly property int historyLimit: 45
  readonly property color tempColor: temp >= 85 ? pulse : neon

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // ---------------------------------------------------------------- data

  function number(value, fallback) {
    var n = Number(value)
    return isFinite(n) ? n : fallback
  }

  function clamp(value, low, high) {
    return Math.max(low, Math.min(high, value))
  }

  function refresh() {
    if (!telemetry.running) telemetry.running = true
  }

  function refreshMode() {
    if (!modeStatusProc.running) modeStatusProc.running = true
  }

  function applyModeStatus(raw) {
    try {
      var data = JSON.parse(raw)
      if (data && typeof data === "object") {
        panel.modeEnabled = data.enabled === true
        panel.modeBoot = typeof data.boot === "string" ? data.boot : ""
      }
    } catch (e) {
      // Leave the last known state alone.
    }
  }

  function setMode(enabled) {
    if (panel.modeBusy) return
    panel.modeBusy = true
    panel.modeMessage = ""
    modeActionProc.command = [panel.modeHelper, enabled ? "on" : "off"]
    modeActionProc.running = true
  }

  function toggleMode() { setMode(!panel.modeEnabled) }

  function applyTelemetry(raw) {
    var data
    try {
      data = JSON.parse(raw)
    } catch (e) {
      panel.online = false
      return
    }
    if (!data || typeof data !== "object") {
      panel.online = false
      return
    }

    panel.cpu = Math.round(clamp(number(data.cpu, 0), 0, 100))
    panel.temp = Math.round(clamp(number(data.temp, 0), 0, 150))
    panel.mem = Math.round(clamp(number(data.mem, 0), 0, 100))
    panel.memUsed = Math.round(clamp(number(data.memUsed, 0), 0, 9999) * 10) / 10
    panel.memTotal = Math.round(clamp(number(data.memTotal, 0), 0, 9999) * 10) / 10
    panel.disk = Math.round(clamp(number(data.disk, 0), 0, 100))
    panel.diskUsed = Math.round(clamp(number(data.diskUsed, 0), 0, 99999))
    panel.diskTotal = Math.round(clamp(number(data.diskTotal, 0), 0, 99999))
    panel.uptime = Math.round(clamp(number(data.uptime, 0), 0, 315360000))
    panel.kernel = typeof data.kernel === "string" ? data.kernel.slice(0, 24) : ""
    panel.online = true

    var next = panel.history.slice()
    next.push(panel.cpu)
    while (next.length > panel.historyLimit) next.shift()
    panel.history = next
  }

  function uptimeText() {
    var seconds = Math.max(0, panel.uptime)
    var days = Math.floor(seconds / 86400)
    var hours = Math.floor((seconds % 86400) / 3600)
    var minutes = Math.floor((seconds % 3600) / 60)
    if (days > 0) return days + "d " + hours + "h"
    if (hours > 0) return hours + "h " + minutes + "m"
    return minutes + "m"
  }

  Timer {
    interval: 2000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: panel.refresh()
  }

  Process {
    id: telemetry
    command: [panel.helper]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: panel.applyTelemetry(String(text || ""))
    }
    onExited: function(exitCode) {
      if (exitCode !== 0) panel.online = false
    }
  }

  Process {
    id: modeStatusProc
    command: [panel.modeHelper, "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: panel.applyModeStatus(String(text || ""))
    }
  }

  Process {
    id: modeActionProc
    stdout: StdioCollector { waitForEnd: true }
    stderr: StdioCollector { waitForEnd: true }
    onExited: function(exitCode) {
      panel.modeBusy = false
      if (exitCode !== 0) panel.modeMessage = "Could not finish — password dialog dismissed?"
      panel.refreshMode()
    }
  }

  Component.onCompleted: refreshMode()

  onOpenedChanged: {
    if (opened) {
      refresh()
      refreshMode()
    }
  }

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  // ---------------------------------------------------------------- IPC

  ShellIpc {
    target: "sri.hud"

    function status(): string {
      return JSON.stringify({
        online: panel.online,
        cpu: panel.cpu,
        temp: panel.temp,
        mem: panel.mem,
        disk: panel.disk,
        uptime: panel.uptime,
        kernel: panel.kernel
      })
    }
    function refresh(): void { panel.refresh() }
    function mode(): string { return JSON.stringify({ enabled: panel.modeEnabled, busy: panel.modeBusy }) }
    function refreshMode(): void { panel.refreshMode() }
    function setMode(action: string): void { panel.setMode(action !== "off") }
    function open(): void { panel.open() }
    function close(): void { panel.close() }
    function show(): void { panel.open() }
    function hide(): void { panel.close() }
    function toggle(): void { panel.toggle() }
  }

  // ---------------------------------------------------------------- bar

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: panel.bar
    text: "\uf2db"
    foreground: panel.modeEnabled && panel.online ? panel.neon : panel.foreground
    labelText: panel.modeEnabled && panel.online && !panel.vertical ? panel.temp + "°" : ""
    slotSize: Style.bar.iconSlot * (labelText !== "" ? 2 : 1)
    active: panel.opened
    useActiveColor: false
    dimmed: !panel.modeEnabled
    tooltipText: !panel.modeEnabled
      ? strings.t("widget.tooltip.off", "Neon mode off — click to restore")
      : panel.online
        ? strings.t("widget.tooltip", "Neon HUD") + " · " + panel.temp + "°C · "
          + panel.cpu + "% · " + panel.mem + "%"
        : strings.t("widget.tooltip.offline", "Neon HUD — telemetry unavailable")

    onPressed: function(b) {
      if (b === Qt.RightButton) panel.refresh()
      else panel.toggle()
    }
  }

  // ---------------------------------------------------------------- panel

  KeyboardPanel {
    id: keyPanel
    anchorItem: button
    owner: panel
    bar: panel.bar
    open: panel.opened
    focusTarget: keyPanel.loadedContent
    contentWidth: keyPanel.fittedContentWidth(Style.space(420))
    contentHeight: keyPanel.fittedContentHeight(keyPanel.loadedContentHeight, Style.space(640))

    content: Component {
      PanelKeyCatcher {
        id: catcher
        implicitHeight: column.implicitHeight

        onActivateRequested: panel.refresh()
        onCloseRequested: panel.close()
        onTextKey: function(text, modifiers) {
          if (String(text).toLowerCase() === "r") panel.refresh()
        }

        HudBackdrop {
          anchors.fill: parent
          accent: panel.neon
          ink: panel.foreground
        }

        // Slow scan sweep, still and invisible when motion is reduced.
        Rectangle {
          id: sweep
          width: parent.width
          height: 1
          y: -1
          color: panel.neon
          opacity: 0.12
          visible: !Style.reduceMotion

          NumberAnimation on y {
            from: 0
            to: catcher.height
            duration: 5200
            loops: Animation.Infinite
            running: !Style.reduceMotion
            easing.type: Easing.Linear
          }
        }

        Column {
          id: column
          width: parent.width
          spacing: Style.space(12)

          PanelHero {
            id: hero
            width: parent.width
            title: strings.t("panel.title", "Neon HUD")
            meta: panel.online
              ? strings.t("panel.meta.online", "Core online") + " · " + panel.uptimeText()
              : strings.t("panel.meta.offline", "No signal")
            detail: panel.online ? panel.temp + "°C" : "—"
            foreground: panel.foreground
            fontFamily: panel.fontFamily
            iconOpacity: panel.online ? 1.0 : 0.45

            iconComponent: Component {
              Text {
                textFormat: Text.PlainText
                text: "\uf2db"
                color: panel.online ? panel.neon : panel.foreground
                font.family: panel.fontFamily
                font.pixelSize: Style.font.display
              }
            }

            // Live LED: a steady core with a slow breathing halo while
            // telemetry is arriving.
            trailingControl: Component {
              Item {
                width: Style.space(18)
                height: Style.space(18)

                Rectangle {
                  anchors.centerIn: parent
                  width: Style.space(6)
                  height: width
                  radius: width / 2
                  color: panel.online ? panel.neon : panel.foreground
                  opacity: panel.online ? 0.95 : 0.35
                }

                Rectangle {
                  id: halo
                  anchors.centerIn: parent
                  width: Style.space(16)
                  height: width
                  radius: width / 2
                  color: "transparent"
                  border.width: 1
                  border.color: panel.online ? panel.neon : panel.foreground
                  visible: panel.online && !Style.reduceMotion

                  SequentialAnimation on opacity {
                    running: halo.visible
                    loops: Animation.Infinite
                    NumberAnimation { from: 0.32; to: 0.08; duration: 1500; easing.type: Easing.InOutSine }
                    NumberAnimation { from: 0.08; to: 0.32; duration: 1500; easing.type: Easing.InOutSine }
                  }
                }
              }
            }
          }

          PanelSeparator {
            foreground: panel.foreground
          }

          Item {
            width: parent.width
            implicitHeight: Math.max(modeLabels.implicitHeight, modeSwitch.implicitHeight)

            Column {
              id: modeLabels
              anchors.left: parent.left
              anchors.right: modeSwitch.left
              anchors.rightMargin: Style.space(14)
              anchors.verticalCenter: parent.verticalCenter
              spacing: Style.space(2)

              PanelSectionHeader {
                text: strings.t("panel.mode", "Neon mode")
                foreground: panel.foreground
                fontFamily: panel.fontFamily
              }

              Text {
                width: parent.width
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                text: panel.modeBusy
                  ? strings.t("panel.mode.busy", "Applying — confirm the password dialog…")
                  : panel.modeMessage !== ""
                    ? panel.modeMessage
                    : panel.modeEnabled
                      ? (panel.modeBoot === "done"
                          ? strings.t("panel.mode.on", "On — boot, login, desktop and apps")
                          : strings.t("panel.mode.partial", "On — desktop only; boot/login need a password"))
                      : strings.t("panel.mode.off", "Off — everything back to stock")
                color: Qt.darker(panel.foreground, panel.modeEnabled ? 1.55 : 1.9)
                font.family: panel.fontFamily
                font.pixelSize: Style.font.caption
              }
            }

            ToggleSwitch {
              id: modeSwitch
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              checked: panel.modeEnabled
              enabled: !panel.modeBusy
              foreground: panel.foreground
              onToggled: panel.toggleMode()
            }
          }

          PanelSeparator {
            foreground: panel.foreground
          }

          Row {
            width: parent.width
            spacing: Style.space(16)

            Gauge {
              id: gauge
              width: Style.space(148)
              height: width
              value: panel.cpu / 100
              readout: panel.cpu + "%"
              caption: strings.t("panel.cpu", "CPU")
              accent: panel.neon
              secondary: panel.pulse
              foreground: panel.foreground
              fontFamily: panel.fontFamily
            }

            Item {
              width: Math.max(0, parent.width - Style.space(148) - Style.space(16))
              height: gauge.height

              Column {
                width: parent.width
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.space(12)

                StatBar {
                  width: parent.width
                  label: strings.t("panel.temp", "Temp")
                  value: panel.temp + "°C"
                  ratio: panel.temp / 100
                  accent: panel.tempColor
                  secondary: panel.tempColor
                  foreground: panel.foreground
                  fontFamily: panel.fontFamily
                }

                StatBar {
                  width: parent.width
                  label: strings.t("panel.mem", "Memory")
                  value: panel.mem + "%"
                  ratio: panel.mem / 100
                  accent: panel.neon
                  secondary: panel.pulse
                  foreground: panel.foreground
                  fontFamily: panel.fontFamily
                }

                StatBar {
                  width: parent.width
                  label: strings.t("panel.disk", "Storage")
                  value: panel.disk + "%"
                  ratio: panel.disk / 100
                  accent: panel.neon
                  secondary: panel.pulse
                  foreground: panel.foreground
                  fontFamily: panel.fontFamily
                }
              }
            }
          }

          Column {
            width: parent.width
            spacing: Style.space(6)

            Item {
              width: parent.width
              implicitHeight: Math.max(traceLabel.implicitHeight, traceMeta.implicitHeight)

              Text {
                id: traceLabel
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: strings.t("panel.trace", "Load trace")
                color: Qt.darker(panel.foreground, 1.5)
                font.family: panel.fontFamily
                font.pixelSize: Style.font.caption
                font.bold: true
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 1.6
              }

              Text {
                id: traceMeta
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: panel.history.length + " / " + panel.historyLimit
                color: Qt.darker(panel.foreground, 1.9)
                font.family: panel.fontFamily
                font.pixelSize: Style.font.caption
              }
            }

            Rectangle {
              width: parent.width
              height: Style.space(64)
              color: Qt.rgba(panel.foreground.r, panel.foreground.g, panel.foreground.b, 0.02)
              border.width: 1
              border.color: Qt.rgba(panel.neon.r, panel.neon.g, panel.neon.b, 0.18)

              Sparkline {
                anchors.fill: parent
                anchors.margins: Style.space(4)
                values: panel.history
                capacity: panel.historyLimit
                accent: panel.neon
                foreground: panel.foreground
              }
            }
          }

          Column {
            width: parent.width
            spacing: Style.space(4)

            PanelSectionHeader {
              text: strings.t("panel.telemetry", "Telemetry")
              foreground: panel.foreground
              fontFamily: panel.fontFamily
            }

            HudRow {
              width: parent.width
              label: strings.t("panel.uptime", "Uptime")
              value: panel.uptimeText()
              foreground: panel.foreground
              accent: panel.neon
              fontFamily: panel.fontFamily
            }

            HudRow {
              width: parent.width
              label: strings.t("panel.kernel", "Kernel")
              value: panel.kernel !== "" ? panel.kernel : "—"
              foreground: panel.foreground
              accent: panel.neon
              fontFamily: panel.fontFamily
            }

            HudRow {
              width: parent.width
              label: strings.t("panel.memory", "Memory")
              value: Commons.I18n.formatNumber(panel.memUsed, 1) + " / "
                + Commons.I18n.formatNumber(panel.memTotal, 1) + " GB"
              foreground: panel.foreground
              accent: panel.neon
              fontFamily: panel.fontFamily
            }

            HudRow {
              width: parent.width
              label: strings.t("panel.storage", "Storage")
              value: Commons.I18n.formatNumber(panel.diskUsed, 0) + " / "
                + Commons.I18n.formatNumber(panel.diskTotal, 0) + " GB"
              foreground: panel.foreground
              accent: panel.neon
              fontFamily: panel.fontFamily
            }
          }

          Item {
            width: parent.width
            height: Style.space(2)
          }

          Text {
            width: parent.width
            textFormat: Text.PlainText
            text: strings.t("panel.hint", "R rescan · ESC close")
            color: Qt.darker(panel.foreground, 1.9)
            font.family: panel.fontFamily
            font.pixelSize: Style.font.caption
          }
        }
      }
    }
  }
}
