import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui

Ui.BarWidget {
  id: root
  moduleName: "nertwork.agents"

  property var pluginService: null
  property bool allowFallbackUsage: false

  readonly property var sharedService: root.pluginService
    ? root.pluginService
    : (root.bar && root.bar.shell
        ? (typeof root.bar.shell.ensureService === "function"
            ? root.bar.shell.ensureService("nertwork.agents")
            : (typeof root.bar.shell.firstPartyServiceFor === "function"
                ? root.bar.shell.firstPartyServiceFor("nertwork.agents")
                : null))
        : null)

  function syncServiceSettings() {
    if (root.sharedService && root.settings) {
      root.sharedService.settings = root.settings
    }
  }

  onSharedServiceChanged: syncServiceSettings()
  onSettingsChanged: syncServiceSettings()
  Component.onCompleted: Qt.callLater(function() {
    root.syncServiceSettings()
    if (!root.sharedService) {
      root.allowFallbackUsage = true
    }
  })

  QtObject {
    id: emptyUsage
    property var currentProvider: null
    property var enabledProviders: []
    function providersByGroup(groupName) { return [] }
    property var effectiveSettings: ({})
    property int selectedIndex: 0
    property bool showCombinedView: false
    property bool showAggregatedSummary: true
    property bool showBarCost: true
    property string barDisplayMode: "total"
    property string barCostWindow: "today"
    property string barCostLabel: ""
    property string barTooltipText: "AI Agents Usage & Quota"
    property string terminalCommand: "xdg-terminal-exec"
    property bool localhostOnly: false
    property real dailyQuotaUsd: 50
    property bool isOverDailyQuota: false
    property bool isActiveProviderOverDailyQuota: false
    property bool isBarOverDailyQuota: false
    property var circuitBreaker: ({ tripped: false, frozenCount: 0, frozen: [] })
    property int circuitBreakerFrozenCount: 0
    property bool isCircuitBreakerTripped: false
    property bool isRefreshing: false
    property bool refreshing: false
    property real aggregatedTotalTodayCost: 0
    property real aggregatedTotal7dCost: 0
    property real aggregatedTotal30dCost: 0
    property real aggregatedTotalTodayTokens: 0
    property real aggregatedTotal30dTokens: 0
    property var workVsPersonalTotals: ({ personalTodayCostUsd: 0, personal7dCostUsd: 0, personal30dCostUsd: 0, personal30dTokens: 0, orgTodayCostUsd: 0, org7dCostUsd: 0, org30dCostUsd: 0, org30dTokens: 0, workTodayCostUsd: 0, work7dCostUsd: 0, work30dCostUsd: 0, work30dTokens: 0 })
    property var meshHostsBreakdown: []
    property var agyFamilyTotals: ({ count: 0, cost30d: 0, tokens30d: 0 })
    property var claudeFamilyTotals: ({ count: 0, cost30d: 0, tokens30d: 0 })
    signal requestOpen()
    signal requestClose()
    signal requestToggle()
    function formatUsd(v, c) { return "$0.00" }
    function formatCompactNumber(v) { return "0" }
    function formatShortDay(v) { return "" }
    function formatUpdatedAt(v) { return "never" }
    function refreshAll(f) {}
    function reloadFiles() {}
    function cycleProvider(d) {}
    function selectProvider(i) {}
    function setSetting(k, v) {}
    function setProviderEnabled(id, en) {}
  }

  Loader {
    id: fallbackUsageLoader
    active: root.allowFallbackUsage && !root.sharedService
    sourceComponent: Component {
      Main {
        settings: root.settings
      }
    }
  }

  readonly property var usage: root.sharedService
    ? root.sharedService
    : (fallbackUsageLoader.item ? fallbackUsageLoader.item : emptyUsage)
  readonly property var usageService: root.usage
  readonly property alias anchorButton: button
  readonly property bool opened: panelLoader.item ? panelLoader.item.opened === true : false
  readonly property bool panelOpened: opened
  readonly property bool popoutSwitchClosing: panelLoader.item ? panelLoader.item.popoutSwitchClosing === true : false
  readonly property bool hasVisibleAgents: usage.enabledProviders.length > 0
  readonly property var activeProvider: usage.currentProvider

  readonly property real displayCostValue: {
    var win = usage.barCostWindow
    if (usage.barDisplayMode === "active" && activeProvider) {
      if (win === "today") return Number(activeProvider.todayCostUsd || 0)
      if (win === "7d") return Number(activeProvider.sevenDayCostUsd || 0)
      return Number(activeProvider.thirtyDayCostUsd || 0)
    }
    if (win === "today") return Number(usage.aggregatedTotalTodayCost || 0)
    if (win === "7d") return Number(usage.aggregatedTotal7dCost || 0)
    return Number(usage.aggregatedTotal30dCost || 0)
  }

  readonly property string barCostLabel: {
    if (root.vertical) return ""
    var cbTripped = usage.isCircuitBreakerTripped === true
    var cbCount = Number(usage.circuitBreakerFrozenCount || 0)
    if (!usage.showBarCost || usage.barDisplayMode === "icon") {
      return cbTripped ? ("CB:" + cbCount) : ""
    }
    var costText = usage.formatUsd(displayCostValue, true)
    return cbTripped ? ("CB:" + cbCount + " · " + costText) : costText
  }

  readonly property string barTooltip: usage.barTooltipText
  readonly property bool isOverDailyQuota: usage.isBarOverDailyQuota !== undefined
    ? !!usage.isBarOverDailyQuota
    : (Number(usage.dailyQuotaUsd || 0) > 0 && Number(usage.aggregatedTotalTodayCost || 0) >= Number(usage.dailyQuotaUsd || 50))
  readonly property bool isCircuitBreakerTripped: usage.isCircuitBreakerTripped === true
  readonly property bool isBarUrgent: root.isOverDailyQuota || root.isCircuitBreakerTripped
  readonly property color rawFgColor: (bar && bar.foreground) ? bar.foreground : Commons.Color.foreground
  readonly property color fgColor: Qt.rgba(
    Math.min(1.0, rawFgColor.r + (1.0 - rawFgColor.r) * 0.42),
    Math.min(1.0, rawFgColor.g + (1.0 - rawFgColor.g) * 0.42),
    Math.min(1.0, rawFgColor.b + (1.0 - rawFgColor.b) * 0.42),
    1.0
  )
  readonly property color urgentColor: "#ff6b6b"

  opacity: 1.0
  implicitWidth: hasVisibleAgents ? button.implicitWidth : 0
  implicitHeight: hasVisibleAgents ? button.implicitHeight : 0
  visible: hasVisibleAgents

  function ensurePanelLoaded() {
    if (!panelLoader.active) {
      panelLoader.active = true
    }
    return panelLoader.item
  }

  function open() {
    var item = ensurePanelLoaded()
    if (item) item.open()
  }

  function close() {
    if (panelLoader.item) panelLoader.item.close()
  }

  function closeForPopoutSwitch() {
    if (panelLoader.item && panelLoader.item.closeForPopoutSwitch) {
      panelLoader.item.closeForPopoutSwitch()
    } else {
      close()
    }
  }

  function toggle() {
    var item = ensurePanelLoaded()
    if (item) item.toggle()
  }

  function openSettings() {
    var item = ensurePanelLoaded()
    if (item) {
      item.showSettings = true
      item.open()
    }
  }

  Connections {
    target: root.usage
    function onRequestOpen() { root.open() }
    function onRequestClose() { root.close() }
    function onRequestToggle() { root.toggle() }
  }

  Ui.WidgetButton {
    id: button
    bar: root.bar
    active: root.opened
    dimmed: false
    opacity: 1.0
    visible: root.hasVisibleAgents
    hasVisualContent: true
    labelVisible: false
    tooltipText: root.barTooltip

    fixedWidth: root.vertical
      ? Style.bar.sizeVertical
      : (root.barCostLabel !== "" ? contentRow.implicitWidth + Style.space(14) : Style.bar.iconSlot)
    fixedHeight: root.vertical ? Style.bar.iconSlot : Style.bar.sizeHorizontal

    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) {
        root.toggle()
      } else if (mouseButton === Qt.MiddleButton) {
        usage.cycleProvider(1)
      } else if (mouseButton === Qt.RightButton) {
        root.openSettings()
      }
    }

    Rectangle {
      visible: root.isBarUrgent && !root.vertical && root.barCostLabel !== ""
      anchors.centerIn: parent
      width: contentRow.implicitWidth + Style.space(12)
      height: Math.min(parent.height - Style.space(4), Style.space(22))
      radius: height / 2
      color: Qt.rgba(1.0, 0.24, 0.24, 0.26)
      border.width: 1
      border.color: Qt.rgba(1.0, 0.38, 0.38, 0.85)
    }

    Row {
      id: contentRow
      anchors.centerIn: parent
      spacing: Style.space(5)

      Text {
        textFormat: Text.PlainText
        renderType: Text.NativeRendering
        anchors.verticalCenter: parent.verticalCenter
        text: "󱚣"
        color: root.isBarUrgent ? root.urgentColor : (button.active && button.useActiveColor ? button.activeColor : root.fgColor)
        font.family: Style.font.family
        font.pixelSize: Style.bar.iconFont
      }

      Text {
        visible: !root.vertical && root.barCostLabel !== ""
        textFormat: Text.PlainText
        renderType: Text.NativeRendering
        anchors.verticalCenter: parent.verticalCenter
        text: root.barCostLabel
        color: root.isBarUrgent ? "#ff9494" : (button.active && button.useActiveColor ? button.activeColor : root.fgColor)
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        font.weight: root.isBarUrgent ? Font.Bold : Font.DemiBold
      }
    }
  }

  Loader {
    id: panelLoader
    active: false
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
  }
}
