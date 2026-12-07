pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Winsounds en la barra: un ícono de cuadrícula y un panel desplegable para
// escuchar, elegir la versión, sortear un inicio, encender o apagar y ajustar
// el volumen. Toda la lógica vive en el comando `winsounds`; acá solo se lee su
// salida JSON y se le pasan órdenes.
BarWidget {
  id: root
  moduleName: "fleketbreaker.winsounds"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // El plugin trae su propia copia del comando y del instalador (D13).
  readonly property string pluginDir: decodeURIComponent(String(Qt.resolvedUrl(".")).replace(/^[a-z]+:\/\//, "")).replace(/\/$/, "")
  readonly property string program: pluginDir + "/bin/winsounds"

  // Integración instalada: comando, hook, servicio, catálogo y audios.
  property bool setupChecked: false
  property bool setupReady: true
  property var setupMissing: []
  property bool settingUp: false
  property bool setupFailed: false

  // Lo que esperan del dueño el bar y KeyboardPanel (igual que qs.Ui.Panel).
  property bool opened: false
  property bool popoutSwitchClosing: false
  function open() { opened = true; refresh() }
  function close() { opened = false }
  function toggle() { opened ? close() : open() }
  function closeForPopoutSwitch() {
    popoutSwitchClosing = true
    close()
    Qt.callLater(function() { popoutSwitchClosing = false })
  }

  // Estado leído de `winsounds list --json` y `winsounds status --json`.
  property var entries: []
  property bool soundsOn: true
  property real volume: 0.7
  property string mode: "random"
  property string fixedId: ""
  property string sessionId: ""
  property bool failed: false

  // Reproducción en curso: "<id>:startup", "<id>:shutdown" o "surprise".
  property string playingKey: ""
  property string surpriseId: ""
  property var pendingPlay: null
  property var pendingActions: []

  // Cursor de teclado: 0 es "Aleatorio", después las versiones en orden.
  property int cursorIndex: -1

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property var rotationEntries: entries.filter(function(e) { return e.rotation })
  readonly property var fixedEntries: entries.filter(function(e) { return !e.rotation && e.startup })
  readonly property var cursorIds: ["random"].concat(rotationEntries.map(function(e) { return e.id }),
                                                    fixedEntries.map(function(e) { return e.id }))
  readonly property string sessionName: nameOf(sessionId)
  readonly property string surpriseName: nameOf(surpriseId)

  readonly property color hoverFill: Style.hoverFillFor(root.bar ? root.bar.foreground : Commons.Color.foreground, Commons.Color.accent)
  readonly property color selectedFill: Style.selectedFillFor(root.bar ? root.bar.foreground : Commons.Color.foreground, Commons.Color.accent)
  readonly property color foreground: root.bar ? root.bar.foreground : Commons.Color.foreground
  readonly property color dim: Qt.darker(foreground, 1.4)
  readonly property string fontFamily: root.bar ? root.bar.fontFamily : Style.font.family

  function nameOf(id) {
    for (let i = 0; i < entries.length; i++) if (entries[i].id === id) return entries[i].name
    return id
  }

  // Texto que sale de archivos: sin marcas que una superficie AutoText pueda
  // interpretar, y con un largo acotado.
  function plain(value, limit) {
    return String(value === undefined || value === null ? "" : value).replace(/[<>&]/g, "").slice(0, limit || 80)
  }

  function parseEntries(text) {
    var data
    try { data = JSON.parse(text) } catch (e) { return null }
    if (!Array.isArray(data)) return null
    var list = []
    for (let i = 0; i < data.length && list.length < 100; i++) {
      const e = data[i]
      if (!e || !/^[a-z0-9][a-z0-9-]{0,63}$/.test(String(e.id))) continue
      list.push({
        id: String(e.id),
        name: plain(e.name, 80),
        year: plain(e.year, 24),
        startup: e.startup === true,
        shutdown: e.shutdown === true,
        rotation: e.rotation === true
      })
    }
    return list
  }

  function applyStatus(text) {
    var data
    try { data = JSON.parse(text) } catch (e) { root.failed = true; return }
    if (!data || typeof data !== "object") { root.failed = true; return }
    root.soundsOn = data.enabled === true
    var v = Number(data.volume)
    if (isFinite(v)) root.volume = Math.max(0, Math.min(1, v))
    root.mode = data.mode === "fixed" ? "fixed" : "random"
    var idPattern = /^[a-z0-9][a-z0-9-]{0,63}$/
    root.fixedId = idPattern.test(String(data.fixed)) ? String(data.fixed) : ""
    root.sessionId = idPattern.test(String(data.session)) ? String(data.session) : ""
    root.failed = false
  }

  function checkSetup() {
    if (!setupProc.running && !root.settingUp) setupProc.running = true
  }
  function runSetup() {
    if (root.settingUp) return
    root.settingUp = true
    root.setupFailed = false
    installProc.running = true
  }
  function applySetup(text) {
    var data
    try { data = JSON.parse(text) } catch (e) { return }
    if (!data || typeof data !== "object") return
    var known = ["command", "startup-hook", "shutdown-service", "catalog", "sounds"]
    var missing = Array.isArray(data.missing)
      ? data.missing.filter(function(m) { return known.indexOf(m) >= 0 }) : []
    root.setupReady = data.ready === true
    root.setupMissing = missing.filter(function(m, i) { return missing.indexOf(m) === i })
    root.setupChecked = true
  }

  function refresh() {
    checkSetup()
    if (!statusProc.running) statusProc.running = true
    if (!listProc.running) listProc.running = true
  }

  // Órdenes que cambian la configuración, de a una y en orden.
  function runAction(args) {
    pendingActions = pendingActions.concat([args])
    if (!actionProc.running) nextAction()
  }
  function nextAction() {
    if (pendingActions.length === 0) { refresh(); return }
    actionProc.command = [root.program].concat(pendingActions[0])
    pendingActions = pendingActions.slice(1)
    actionProc.running = true
  }

  function choose(id) {
    if (id === "random") { root.mode = "random"; root.fixedId = "" }
    else { root.mode = "fixed"; root.fixedId = id }
    runAction(["set", id])
  }
  function setSoundsOn(on) {
    root.soundsOn = on
    runAction([on ? "on" : "off"])
  }
  function setVolume(v) {
    var rounded = Math.round(Math.max(0, Math.min(1, v)) * 100) / 100
    root.volume = rounded
    runAction(["volume", String(rounded)])
  }

  // Una sola reproducción a la vez: la nueva corta la anterior.
  function play(key) {
    if (root.playingKey === key) { stopPlaying(); return }
    var args = key === "surprise" ? ["surprise"] : ["preview", key.split(":")[0], key.split(":")[1]]
    root.pendingPlay = { key: key, command: [root.program].concat(args) }
    if (playProc.running) playProc.running = false
    else startPending()
  }
  function startPending() {
    if (!root.pendingPlay) return
    root.playingKey = root.pendingPlay.key
    root.surpriseId = ""
    playProc.command = root.pendingPlay.command
    root.pendingPlay = null
    playProc.running = true
  }
  function stopPlaying() {
    root.pendingPlay = null
    if (playProc.running) playProc.running = false
  }

  function moveCursor(delta) {
    var count = cursorIds.length
    if (count === 0) return
    cursorIndex = cursorIndex < 0 ? 0 : Math.max(0, Math.min(count - 1, cursorIndex + delta))
  }

  onOpenedChanged: if (!opened) cursorIndex = -1

  Component.onCompleted: { statusProc.running = true; setupProc.running = true }

  Process {
    id: setupProc
    command: [root.program, "setup-status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applySetup(text)
    }
  }

  // Instala o actualiza la integración con el instalador del propio plugin.
  Process {
    id: installProc
    command: ["bash", root.pluginDir + "/install.sh"]
    onExited: function(exitCode) {
      root.settingUp = false
      root.setupFailed = exitCode !== 0
      root.refresh()
    }
  }

  // omarchy-shell fleketbreaker.winsounds open|close|toggle|setup
  Commons.ShellIpc {
    target: root.moduleName
    function open(): void { root.open() }
    function close(): void { root.close() }
    function toggle(): void { root.toggle() }
    function setup(): void { root.open(); root.runSetup() }
  }

  Process {
    id: statusProc
    command: [root.program, "status", "--json"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applyStatus(text)
    }
    onExited: function(exitCode) { if (exitCode !== 0) root.failed = true }
  }

  Process {
    id: listProc
    command: [root.program, "list", "--json"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var list = root.parseEntries(text)
        if (list) root.entries = list
        else root.failed = true
      }
    }
    onExited: function(exitCode) { if (exitCode !== 0) root.failed = true }
  }

  Process {
    id: actionProc
    onExited: function(exitCode) {
      if (exitCode !== 0) root.failed = true
      root.nextAction()
    }
  }

  Process {
    id: playProc
    stdout: SplitParser {
      onRead: function(line) {
        if (root.playingKey === "surprise" && /^[a-z0-9][a-z0-9-]{0,63}$/.test(line)) root.surpriseId = line
      }
    }
    onExited: {
      root.playingKey = ""
      root.surpriseId = ""
      root.startPending()
    }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "\u{F0570}"
    dimmed: !root.soundsOn
    tooltipText: root.sessionId !== ""
      ? strings.t("tooltip").arg(root.sessionName)
      : strings.t("tooltip.none")
    onPressed: function(mouseButton) { root.toggle() }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(380))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight, Style.space(560))

    content: PanelKeyCatcher {
      id: keyCatcher
      implicitHeight: panelColumn.implicitHeight
      anchors.fill: parent
      onMoveRequested: function(dx, dy) { if (dy !== 0) root.moveCursor(dy) }
      onActivateRequested: {
        if (root.cursorIndex >= 0 && root.cursorIndex < root.cursorIds.length) root.choose(root.cursorIds[root.cursorIndex])
      }
      onCloseRequested: root.close()
      onTabRequested: function(direction) {
        if (root.bar && typeof root.bar.switchPanelFrom === "function") root.bar.switchPanelFrom(root, direction)
      }

      ScrollView {
        id: scrollArea
        anchors.fill: parent
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical.policy: panelColumn.implicitHeight > height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff

        Column {
          id: panelColumn
          width: scrollArea.availableWidth
          spacing: Style.space(14)

          // Encabezado como PanelHero, pero la sesión puede ocupar dos líneas.
          Item {
            id: hero
            width: parent.width
            implicitHeight: Math.max(heroIcon.implicitHeight, heroLabels.implicitHeight, powerSwitch.implicitHeight)

            Text {
              id: heroIcon
              textFormat: Text.PlainText
              text: "\u{F0570}"
              color: root.foreground
              opacity: root.soundsOn ? 1.0 : 0.5
              font.family: root.fontFamily
              font.pixelSize: Style.font.display
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
            }

            ToggleSwitch {
              id: powerSwitch
              checked: root.soundsOn
              foreground: root.foreground
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              onToggled: root.setSoundsOn(!root.soundsOn)

              PanelToolTip {
                visible: powerSwitch.containsMouse
                text: root.soundsOn ? strings.t("toggle.off") : strings.t("toggle.on")
                fontFamily: root.fontFamily
              }
            }

            Column {
              id: heroLabels
              anchors.left: heroIcon.right
              anchors.leftMargin: Style.heroTitleInset(heroIcon.width)
              anchors.right: parent.right
              anchors.rightMargin: powerSwitch.width + Style.space(12)
              anchors.verticalCenter: parent.verticalCenter
              spacing: Style.space(2)

              Text {
                width: parent.width
                textFormat: Text.PlainText
                text: strings.t("title")
                color: root.foreground
                font.family: root.fontFamily
                font.pixelSize: Style.font.title
                font.bold: true
                elide: Text.ElideRight
              }

              Text {
                width: parent.width
                textFormat: Text.PlainText
                text: (root.sessionId !== "" ? strings.t("session").arg(root.sessionName) : strings.t("session.none")).toUpperCase()
                color: root.dim
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
                font.bold: true
                font.letterSpacing: 1.2
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
              }
            }
          }

          Text {
            visible: root.failed && root.setupReady
            width: parent.width
            textFormat: Text.PlainText
            text: strings.t("error")
            color: Commons.Color.urgent
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            wrapMode: Text.WordWrap
          }

          // ---- Set up: falta la integración o quedó desactualizada ----
          Column {
            visible: root.setupChecked && (!root.setupReady || root.settingUp || root.setupFailed)
            width: parent.width
            spacing: Style.space(8)

            PanelSeparator { foreground: root.foreground }

            PanelSectionHeader {
              text: strings.t("setup.title")
              foreground: root.foreground
              fontFamily: root.fontFamily
            }

            Text {
              width: parent.width
              textFormat: Text.PlainText
              text: root.settingUp ? strings.t("setup.running")
                : root.setupFailed ? strings.t("setup.failed")
                : strings.t("setup.body").arg(root.setupMissing.map(function(m) { return strings.t("missing." + m) }).join(", "))
              color: root.setupFailed && !root.settingUp ? Commons.Color.urgent : root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              wrapMode: Text.WordWrap
            }

            Button {
              visible: !root.setupReady || root.settingUp
              x: Math.max(Style.spacing.hairline, Style.normalBorderWidth)
              width: parent.width - 2 * x
              bordered: true
              selected: true
              enabled: !root.settingUp
              foreground: root.foreground
              fontFamily: root.fontFamily
              iconText: "\u{F0493}"
              text: root.settingUp ? strings.t("setup.busy") : strings.t("setup.button")
              onClicked: root.runSetup()
            }
          }

          PanelSeparator { foreground: root.foreground }

          // ---- Volumen ----
          Column {
            width: parent.width
            spacing: Style.space(6)

            Item {
              width: parent.width
              implicitHeight: Math.max(volumeHeader.implicitHeight, volumePercent.implicitHeight)

              PanelSectionHeader {
                id: volumeHeader
                text: strings.t("volume")
                foreground: root.foreground
                fontFamily: root.fontFamily
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
              }

              Text {
                id: volumePercent
                textFormat: Text.PlainText
                text: Commons.I18n.formatNumber(Math.round((volumeSlider.dragging ? volumeSlider.liveValue : root.volume) * 100)) + "%"
                color: root.dim
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
                font.bold: true
                anchors.right: parent.right
                anchors.rightMargin: Style.space(6)
                anchors.verticalCenter: parent.verticalCenter
              }
            }

            Item {
              width: parent.width
              height: volumeSlider.implicitHeight + Style.spacing.controlGap

              PanelSlider {
                id: volumeSlider
                bar: root.bar
                anchors.fill: parent
                anchors.leftMargin: Style.space(6)
                anchors.rightMargin: Style.space(6)
                minimum: 0
                maximum: 1
                step: 0.05
                value: root.volume
                onReleased: function(v) { root.setVolume(v) }
              }
            }
          }

          // ---- Sorpresa ----
          Column {
            width: parent.width
            spacing: Style.space(6)

            // El borde queda dentro del recorte del panel, alineado con los separadores.
            Button {
              x: Math.max(Style.spacing.hairline, Style.normalBorderWidth)
              width: parent.width - 2 * x
              bordered: true
              selected: root.playingKey === "surprise"
              foreground: root.foreground
              fontFamily: root.fontFamily
              iconText: root.playingKey === "surprise" ? "\u{F04DB}" : "\u{F076E}"
              text: root.playingKey === "surprise" ? strings.t("surprise.stop") : strings.t("surprise")
              onClicked: root.play("surprise")
            }

            Text {
              width: parent.width
              visible: root.playingKey !== ""
              textFormat: Text.PlainText
              horizontalAlignment: Text.AlignHCenter
              text: strings.t("playing").arg(root.playingKey === "surprise"
                ? root.surpriseName
                : root.nameOf(root.playingKey.split(":")[0]))
              color: root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              wrapMode: Text.WordWrap
            }
          }

          PanelSeparator { foreground: root.foreground }

          // ---- Versiones ----
          Column {
            width: parent.width
            spacing: Style.space(2)

            ChoiceRow {
              width: parent.width
              entryId: "random"
              label: strings.t("random")
              caption: strings.t("random.hint")
              cursorPosition: 0
              scrollView: scrollArea
            }

            Item { width: 1; height: Style.space(8) }

            PanelSectionHeader {
              visible: root.rotationEntries.length > 0
              text: strings.t("section.rotation")
              foreground: root.foreground
              fontFamily: root.fontFamily
            }

            Repeater {
              model: root.rotationEntries
              ChoiceRow {
                required property var modelData
                required property int index
                width: panelColumn.width
                entry: modelData
                entryId: modelData.id
                label: modelData.name
                caption: modelData.year
                cursorPosition: 1 + index
                scrollView: scrollArea
              }
            }

            Item { width: 1; height: Style.space(8); visible: root.fixedEntries.length > 0 }

            PanelSectionHeader {
              visible: root.fixedEntries.length > 0
              text: strings.t("section.fixed")
              foreground: root.foreground
              fontFamily: root.fontFamily
            }

            Repeater {
              model: root.fixedEntries
              ChoiceRow {
                required property var modelData
                required property int index
                width: panelColumn.width
                entry: modelData
                entryId: modelData.id
                label: modelData.name
                caption: modelData.year
                cursorPosition: 1 + root.rotationEntries.length + index
                scrollView: scrollArea
              }
            }
          }
        }
      }
    }
  }

  // Fila elegible: "Aleatorio" o una versión, con sus botones de escucha.
  component ChoiceRow: CursorSurface {
    id: row
    property var entry: null
    property string entryId: ""
    property string label: ""
    property string caption: ""
    property int cursorPosition: -1

    readonly property bool isActive: entryId === "random"
      ? root.mode === "random"
      : root.mode === "fixed" && root.fixedId === entryId

    hasCursor: root.cursorIndex === cursorPosition
    current: isActive
    foreground: root.foreground
    fill: root.hoverFill
    currentFill: root.selectedFill
    implicitHeight: rowInner.implicitHeight + Style.spacing.xl

    // La lista con scroll del panel, para seguir al cursor de teclado.
    property Item scrollView: null

    onHasCursorChanged: if (hasCursor && scrollView) {
      const flick = scrollView.contentItem
      const point = row.mapToItem(flick.contentItem, 0, 0)
      if (point.y < flick.contentY) flick.contentY = point.y
      else if (point.y + row.height > flick.contentY + scrollView.height)
        flick.contentY = point.y + row.height - scrollView.height
    }

    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onContainsMouseChanged: if (containsMouse) root.cursorIndex = row.cursorPosition
      onClicked: root.choose(row.entryId)
    }

    Row {
      id: rowInner
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.leftMargin: Style.space(6)
      anchors.rightMargin: Style.space(6)
      spacing: Style.space(8)

      Text {
        textFormat: Text.PlainText
        text: row.isActive ? "\u{F012C}" : ""
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.title
        width: Style.space(22)
        horizontalAlignment: Text.AlignHCenter
        anchors.verticalCenter: parent.verticalCenter
      }

      Column {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - Style.space(22) - actions.width - parent.spacing * 2
        spacing: Style.space(1)

        Text {
          width: parent.width
          textFormat: Text.PlainText
          text: row.label
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.body
          font.bold: row.isActive
          wrapMode: Text.WordWrap
        }

        Text {
          width: parent.width
          visible: text !== ""
          textFormat: Text.PlainText
          text: row.caption
          color: root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          wrapMode: Text.WordWrap
        }
      }

      Row {
        id: actions
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(4)
        visible: row.entry !== null

        PanelActionButton {
          readonly property string key: row.entryId + ":startup"
          enabled: !!row.entry && row.entry.startup
          foreground: root.foreground
          fontFamily: root.fontFamily
          iconText: root.playingKey === key ? "\u{F04DB}" : "\u{F040A}"
          tooltipText: root.playingKey === key ? strings.t("stop") : strings.t("play.startup")
          onClicked: root.play(key)
        }

        PanelActionButton {
          readonly property string key: row.entryId + ":shutdown"
          enabled: !!row.entry && row.entry.shutdown
          foreground: root.foreground
          fontFamily: root.fontFamily
          iconText: root.playingKey === key ? "\u{F04DB}" : "\u{F0425}"
          tooltipText: root.playingKey === key ? strings.t("stop") : strings.t("play.shutdown")
          onClicked: root.play(key)
        }
      }
    }
  }
}
