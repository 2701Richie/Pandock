import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Widgets
import QtQuick.Dialogs
import "../dock" as Dock
import "." as Settings

Window {
  id: root
  width: 560
  height: 760
  minimumWidth: 500
  minimumHeight: 600
  visible: Settings.State.opened
  title: "Pond Dock Settings"
  color: "#17191f"
  flags: Qt.Window | Qt.WindowTitleHint | Qt.WindowSystemMenuHint | Qt.WindowMinimizeButtonHint | Qt.WindowCloseButtonHint
  property var selectedApps: []
  function searchMatches(keywords) {
    const query = search.text.trim().toLowerCase();
    if (!query) return true;
    return query.split(/\s+/).every(word => keywords.includes(word));
  }
  onClosing: Settings.State.close()

  component SectionTitle: Text {
    required property string textValue
    color: "#f1f2f5"
    font.pixelSize: 17
    font.weight: Font.DemiBold
    text: textValue
  }
  component ToggleRow: Row {
    required property string label
    required property string key
    width: parent.width
    spacing: 12
    Text { text: parent.label; color: "#e7e9ee"; width: 370; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight }
    Switch { checked: Dock.State[parent.key]; onToggled: Dock.State.setValue(parent.key, checked) }
  }
  component SliderRow: Column {
    required property string label
    required property string key
    required property real fromValue
    required property real toValue
    width: parent.width
    spacing: 4
    Text { text: parent.label + " · " + (parent.key === "opacity" ? Math.round(Dock.State[parent.key] * 100) + "%" : Dock.State[parent.key]); color: "#c5c9d2" }
    Slider { width: parent.width; from: parent.fromValue; to: parent.toValue; value: Dock.State[parent.key]; onMoved: Dock.State.setValue(parent.key, value) }
  }

  FileDialog {
    id: exportDialog
    title: "Export Pond Dock appearance"
    fileMode: FileDialog.SaveFile
    nameFilters: ["JSON files (*.json)"]
    defaultSuffix: "json"
    currentFile: "file://" + Quickshell.env("HOME") + "/Documents/pond-dock-appearance.json"
    onAccepted: Dock.State.exportAppearance(selectedFile.toLocalFile())
  }
  FileDialog {
    id: importDialog
    title: "Import Pond Dock appearance"
    fileMode: FileDialog.OpenFile
    nameFilters: ["JSON files (*.json)"]
    onAccepted: Dock.State.importAppearance(selectedFile.toLocalFile())
  }

  ScrollView {
    anchors.fill: parent
    anchors.margins: 24
    clip: true
    Column {
      width: root.width - 48
      spacing: 15

      Text { text: "Pond Dock"; color: "#f1f2f5"; font.pixelSize: 27; font.weight: Font.DemiBold }
      Text { text: "A dock that behaves the way you want."; color: "#a9aeba"; font.pixelSize: 13 }
      Row {
        width: parent.width; spacing: 10
        TextField { id: search; width: parent.width * 0.62; placeholderText: "Search settings…"; selectByMouse: true }
        ComboBox { id: category; width: parent.width * 0.34; model: ["All settings", "Behavior", "Appearance", "Applications", "Presets"]; currentIndex: 0 }
      }

      Column {
        width: parent.width; spacing: 12
        visible: (category.currentIndex === 0 || category.currentText === "Behavior")
          && root.searchMatches("behavior auto hide fullscreen workspace monitor enabled reserve space delay")
        SectionTitle { textValue: "Behavior" }
        ToggleRow { label: "Enable dock"; key: "enabled" }
        ToggleRow { label: "Auto-hide"; key: "autoHide" }
        ToggleRow { label: "Hide when a window is fullscreen"; key: "hideFullscreen" }
        ToggleRow { label: "Reserve workspace space"; key: "reserveSpace" }
        ToggleRow { label: "Show on all monitors"; key: "allScreens" }
        ToggleRow { label: "Show pinned applications"; key: "showPinned" }
        ToggleRow { label: "Show running applications"; key: "showRunning" }
        ToggleRow { label: "Show apps from other workspaces"; key: "showOtherWorkspaces" }
        SliderRow { label: "Reveal delay (ms)"; key: "revealDelay"; fromValue: 0; toValue: 800 }
        SliderRow { label: "Hide delay (ms)"; key: "hideDelay"; fromValue: 100; toValue: 2000 }
      }

      Rectangle { width: parent.width; height: 1; color: "#343741"; visible: category.currentIndex === 0 }
      Column {
        width: parent.width; spacing: 12
        visible: (category.currentIndex === 0 || category.currentText === "Appearance")
          && root.searchMatches("appearance icon size spacing opacity magnification labels hover animation motion radius background")
        SectionTitle { textValue: "Appearance" }
        Text { text: "Live preview"; color: "#c5c9d2" }
        Rectangle {
          width: parent.width; height: 88; radius: Dock.State.cornerRadius
          color: Dock.State.backgroundStyle === "solid" ? "#24252d" : "#30313a"
          border.width: 1; border.color: "#555866"
          Row {
            anchors.centerIn: parent; spacing: Dock.State.spacing
            Repeater {
              model: Dock.State.pinnedApps.slice(0, 6)
              delegate: IconImage {
                required property string modelData
                width: Dock.State.iconSize * 0.72; height: width
                source: Dock.State.appIcon(modelData)
                asynchronous: true
              }
            }
          }
        }
        ToggleRow { label: "Icon magnification"; key: "magnification" }
        ToggleRow { label: "Show app names on hover"; key: "showLabels" }
        ToggleRow { label: "Show window-count badges"; key: "showWindowCount" }
        SliderRow { label: "Icon size (px)"; key: "iconSize"; fromValue: 32; toValue: 60 }
        SliderRow { label: "Icon spacing (px)"; key: "spacing"; fromValue: 4; toValue: 16 }
        SliderRow { label: "Background opacity"; key: "opacity"; fromValue: 0.45; toValue: 1 }
        SliderRow { label: "Corner radius (px)"; key: "cornerRadius"; fromValue: 8; toValue: 32 }
        Row {
          width: parent.width; spacing: 12
          Text { text: "Hover effect"; color: "#e7e9ee"; width: 180; anchors.verticalCenter: parent.verticalCenter }
          ComboBox { model: ["none", "lift", "zoom", "glow"]; currentIndex: model.indexOf(Dock.State.hoverEffect); onActivated: Dock.State.setValue("hoverEffect", currentText) }
        }
        Row {
          width: parent.width; spacing: 12
          Text { text: "Animation"; color: "#e7e9ee"; width: 180; anchors.verticalCenter: parent.verticalCenter }
          ComboBox { model: ["full", "reduced", "off"]; currentIndex: model.indexOf(Dock.State.motion); onActivated: Dock.State.setValue("motion", currentText) }
        }
        Row {
          width: parent.width; spacing: 12
          Text { text: "Background"; color: "#e7e9ee"; width: 180; anchors.verticalCenter: parent.verticalCenter }
          ComboBox { model: ["theme", "solid"]; currentIndex: model.indexOf(Dock.State.backgroundStyle); onActivated: Dock.State.setValue("backgroundStyle", currentText) }
        }
        Row {
          width: parent.width; spacing: 12
          Text { text: "Dock position"; color: "#e7e9ee"; width: 180; anchors.verticalCenter: parent.verticalCenter }
          ComboBox { model: ["bottom", "top"]; currentIndex: Dock.State.position === "top" ? 1 : 0; onActivated: Dock.State.setValue("position", currentText) }
        }
      }

      Rectangle { width: parent.width; height: 1; color: "#343741"; visible: category.currentIndex === 0 }
      Column {
        width: parent.width; spacing: 10
        visible: (category.currentIndex === 0 || category.currentText === "Applications")
          && root.searchMatches("applications pinned groups folders app search installed")
        SectionTitle { textValue: "Applications" }
        Text { text: "Pinned applications"; color: "#c5c9d2"; font.weight: Font.DemiBold }
        Repeater {
          model: Dock.State.pinnedApps
          delegate: Item {
            id: pinItem
            required property string modelData
            required property int index
            width: parent.width
            height: pinRow.implicitHeight
            Drag.active: pinDrag.active
            Drag.source: pinItem
            Drag.hotSpot.x: width / 2
            Drag.hotSpot.y: height / 2
            opacity: pinDrag.active ? 0.55 : 1
            DragHandler { id: pinDrag; target: null }
            DropArea {
              anchors.fill: parent
              onEntered: drag => {
                if (drag.source && drag.source !== pinItem && drag.source.modelData)
                  Dock.State.movePinTo(drag.source.modelData, pinItem.index);
              }
            }
            Row {
              id: pinRow
              anchors.fill: parent
              spacing: 7
              CheckBox { checked: root.selectedApps.includes(pinItem.modelData); onToggled: {
                const next = root.selectedApps.slice();
                const i = next.indexOf(pinItem.modelData);
                if (checked && i < 0) next.push(pinItem.modelData); else if (!checked && i >= 0) next.splice(i, 1);
                root.selectedApps = next;
              } }
              Text { text: "⠿"; color: "#7f8490"; font.pixelSize: 18; anchors.verticalCenter: parent.verticalCenter }
              Text { text: Dock.State.appName(pinItem.modelData); color: "#e7e9ee"; width: 265; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter }
              Button { text: "↑"; enabled: pinItem.index > 0; onClicked: Dock.State.movePin(pinItem.modelData, -1) }
              Button { text: "↓"; enabled: pinItem.index < Dock.State.pinnedApps.length - 1; onClicked: Dock.State.movePin(pinItem.modelData, 1) }
              Button { text: "×"; onClicked: Dock.State.removeApp(pinItem.modelData) }
            }
          }
        }
        Row {
          width: parent.width; spacing: 8
          TextField { id: groupName; width: 220; placeholderText: "New group name" }
          Button { text: "Create group from selected"; enabled: root.selectedApps.length > 1 && groupName.text.trim().length > 0
            onClicked: { if (Dock.State.addGroup(groupName.text, root.selectedApps)) { root.selectedApps = []; groupName.clear(); } } }
        }
        Text { text: "Groups and folder stacks"; color: "#c5c9d2"; font.weight: Font.DemiBold }
        Repeater {
          model: Dock.State.appGroups
          delegate: Row {
            required property var modelData
            width: parent.width; spacing: 10
            TextField { width: 300; text: modelData.name; placeholderText: "Group name"
              onEditingFinished: Dock.State.renameGroup(modelData.id, text) }
            Text { text: modelData.apps.length + " apps"; color: "#a9aeba"; anchors.verticalCenter: parent.verticalCenter }
            Button { text: "Remove"; onClicked: Dock.State.removeGroup(modelData.id) }
          }
        }
        TextField { id: appSearch; width: parent.width; placeholderText: "Search installed applications to pin…" }
        Repeater {
          model: Dock.State.availableApps(appSearch.text)
          delegate: Button { required property var modelData; width: parent.width; text: modelData.name; onClicked: Dock.State.addApp(modelData.id) }
        }
      }

      Rectangle { width: parent.width; height: 1; color: "#343741"; visible: category.currentIndex === 0 }
      Column {
        width: parent.width; spacing: 10
        visible: (category.currentIndex === 0 || category.currentText === "Presets")
          && root.searchMatches("presets save load delete reset defaults")
        SectionTitle { textValue: "Presets" }
        Text { text: "Save and restore your appearance preferences. Presets stay in your local settings."; color: "#a9aeba"; wrapMode: Text.WordWrap }
        Row {
          width: parent.width; spacing: 8
          TextField { id: presetName; width: 250; placeholderText: "Preset name" }
          Button { text: "Save preset"; enabled: presetName.text.trim().length > 0
            onClicked: { Dock.State.savePreset(presetName.text); presetName.clear(); } }
        }
        Repeater {
          model: Dock.State.presets
          delegate: Row {
            required property var modelData
            width: parent.width; spacing: 8
            Text { text: modelData.name; color: "#e7e9ee"; width: 330; anchors.verticalCenter: parent.verticalCenter }
            Button { text: "Load"; onClicked: Dock.State.loadPreset(modelData.name) }
            Button { text: "Delete"; onClicked: Dock.State.deletePreset(modelData.name) }
          }
        }
        Row {
          width: parent.width; spacing: 8
          Button { text: "Export appearance…"; onClicked: exportDialog.open() }
          Button { text: "Import appearance…"; onClicked: importDialog.open() }
        }
        Button { text: "Restore default dock settings"; onClicked: Dock.State.resetDefaults() }
      }

      Row {
        width: parent.width; spacing: 10
        Button { text: "Close"; onClicked: Settings.State.close() }
        Button { text: "Open project folder"; onClicked: Qt.openUrlExternally("file://" + Quickshell.env("HOME") + "/Projects/pond-dock") }
      }
      Text { text: "Pond Dock · Settings are stored locally on this computer."; color: "#7f8490"; font.pixelSize: 11 }
    }
  }
}
