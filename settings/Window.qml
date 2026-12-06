import QtQuick
import QtQuick.Controls
import Quickshell
import "../dock" as Dock
import "." as Settings
Window {
  id: root
  width: 440; height: 680
  visible: Settings.State.opened
  title: "Pond Dock Settings"
  color: "#17191f"
  flags: Qt.Window | Qt.WindowTitleHint | Qt.WindowSystemMenuHint | Qt.WindowMinimizeButtonHint | Qt.WindowCloseButtonHint
  onClosing: Settings.State.close()
  ScrollView {
    anchors.fill: parent
    anchors.margins: 22
    Column {
      width: parent.width
      spacing: 14
      Text { text: "Pond Dock"; color: "#f1f2f5"; font.pixelSize: 25; font.weight: Font.DemiBold }
      Text { text: "Customize your dock"; color: "#a9aeba"; font.pixelSize: 13 }
      component ToggleRow: Row {
        required property string label
        required property string key
        spacing: 12
        width: parent.width
        Text { text: parent.label; color: "#e7e9ee"; width: 270; anchors.verticalCenter: parent.verticalCenter }
        Switch { checked: Dock.State[parent.key]; onToggled: Dock.State.setValue(parent.key, checked) }
      }
      ToggleRow { label: "Enable dock"; key: "enabled" }
      ToggleRow { label: "Auto-hide"; key: "autoHide" }
      ToggleRow { label: "Hide in fullscreen"; key: "hideFullscreen" }
      ToggleRow { label: "Reserve workspace space"; key: "reserveSpace" }
      ToggleRow { label: "Show on all monitors"; key: "allScreens" }
      ToggleRow { label: "Show pinned applications"; key: "showPinned" }
      ToggleRow { label: "Show running applications"; key: "showRunning" }
      ToggleRow { label: "Show apps from other workspaces"; key: "showOtherWorkspaces" }
      ToggleRow { label: "Icon magnification"; key: "magnification" }
      Text { text: "Position"; color: "#c5c9d2" }
      ComboBox { model: ["bottom", "top"]; currentIndex: Dock.State.position === "top" ? 1 : 0; onActivated: Dock.State.setValue("position", currentText) }
      Text { text: "Icon size · " + Dock.State.iconSize + " px"; color: "#c5c9d2" }
      Slider { width: parent.width; from: 32; to: 60; value: Dock.State.iconSize; onMoved: Dock.State.setValue("iconSize", value) }
      Text { text: "Spacing · " + Dock.State.spacing + " px"; color: "#c5c9d2" }
      Slider { width: parent.width; from: 4; to: 16; value: Dock.State.spacing; onMoved: Dock.State.setValue("spacing", value) }
      Text { text: "Background opacity · " + Math.round(Dock.State.opacity * 100) + "%"; color: "#c5c9d2" }
      Slider { width: parent.width; from: 0.45; to: 1; value: Dock.State.opacity; onMoved: Dock.State.setValue("opacity", value) }
      Text { text: "Pinned applications"; color: "#c5c9d2"; font.weight: Font.DemiBold }
      Repeater {
        model: Dock.State.pinnedApps
        delegate: Row {
          required property string modelData
          required property int index
          width: parent.width; spacing: 8
          Text { text: Dock.State.appName(parent.modelData); color: "#e7e9ee"; width: 260; elide: Text.ElideRight }
          Button { text: "↑"; enabled: index > 0; onClicked: Dock.State.movePin(modelData, -1) }
          Button { text: "↓"; enabled: index < Dock.State.pinnedApps.length - 1; onClicked: Dock.State.movePin(modelData, 1) }
          Button { text: "×"; onClicked: Dock.State.removeApp(modelData) }
        }
      }
      TextField { id: search; width: parent.width; placeholderText: "Search installed applications to pin…" }
      Repeater {
        model: Dock.State.availableApps(search.text)
        delegate: Button { required property var modelData; width: parent.width; text: modelData.name; onClicked: Dock.State.addApp(modelData.id) }
      }
      Button { text: "Close"; onClicked: Settings.State.close() }
    }
  }
}