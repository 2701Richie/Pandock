import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import ".." as Shell
import "." as Dock
import "../settings" as Settings

PanelWindow {
  id: root
  required property var screen

  readonly property real panelHeight: Dock.State.iconSize + 42
  readonly property real dockHeight: Dock.State.iconSize + 24
  readonly property real dockWidth: {
    const items = Dock.State.itemsForOutput(screen.name);
    const contentWidth = items.reduce((total, item) => total + (item.separator ? 1 : Dock.State.iconSize + 4), 0)
        + Math.max(0, items.length - 1) * Dock.State.spacing + 28;
    return Math.min(Math.max(0, width - 32), contentWidth);
  }
  readonly property real dockX: (width - dockWidth) / 2
  readonly property real dockY: Dock.State.position === "top"
      ? (revealed ? 10 : -dockHeight + 3)
      : (revealed ? panelHeight - dockHeight - 10 : panelHeight - 3)
  readonly property bool fullscreenCovered: {
    const top = ToplevelManager.activeToplevel;
    return top !== null && top.fullscreen && top.screens.some(output => output.name === screen.name);
  }
  readonly property bool displayMatches: Dock.State.allScreens || screen.name === Shell.Displays.primary
  property bool dockHovered: false
  property bool edgeHovered: false
  property bool contextMenuOpen: false
  readonly property bool revealed: !Dock.State.autoHide || dockHovered || edgeHovered || contextMenuOpen

  function scheduleHide() {
    if (Dock.State.autoHide && !dockHovered)
      hideTimer.restart();
  }
  function reveal() {
    hideTimer.stop();
    edgeHovered = true;
  }

  Timer {
    id: hideTimer
    interval: 450
    onTriggered: if (!root.dockHovered) root.edgeHovered = false
  }

  screen: root.screen
  visible: Dock.State.loaded && Dock.State.enabled && displayMatches
      && (!Dock.State.hideFullscreen || !fullscreenCovered)
  color: "transparent"
  implicitWidth: screen.width
  implicitHeight: panelHeight
  anchors {
    left: true
    right: true
    top: Dock.State.position === "top"
    bottom: Dock.State.position === "bottom"
  }
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.namespace: "pond-dock-" + (screen ? screen.name : "unknown")
  WlrLayershell.exclusionMode: Dock.State.reserveSpace ? ExclusionMode.Normal : ExclusionMode.Ignore
  exclusiveZone: Dock.State.reserveSpace ? panelHeight : 0

  mask: Region {
    Region {
      x: root.dockX
      y: root.dockY
      width: root.dockWidth
      height: root.dockHeight
    }
    Region {
      x: 0
      y: Dock.State.position === "top" ? 0 : Math.max(0, root.height - 3)
      width: root.width
      height: 3
    }
  }

  Item {
    id: dockSurface
    x: root.dockX
    y: root.dockY
    width: root.dockWidth
    height: root.dockHeight
    transformOrigin: Item.Center
    opacity: root.revealed ? 1 : 0
    scale: root.revealed ? 1 : 0.94
    Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    Shell.Shadow {
      anchors.fill: background
      cornerRadius: background.radius
      shadows: Shell.PanelStyle.controlShadows
    }
    Rectangle {
      id: background
      anchors.fill: parent
      radius: Shell.Theme.sidebarCardRadius + 4
      color: Qt.alpha(Shell.Theme.colors.sidebarBackground, Dock.State.opacity)
      border.width: Shell.Theme.sidebarStrokeWidth
      border.color: Shell.Theme.sidebarBorder
      antialiasing: true
    }

    Flickable {
      id: appViewport
      anchors.fill: parent
      anchors.margins: 12
      clip: true
      contentWidth: appRow.implicitWidth
      contentHeight: height
      boundsBehavior: Flickable.StopAtBounds
      interactive: contentWidth > width
      Row {
        id: appRow
        spacing: Dock.State.spacing
        height: appViewport.height
        Repeater {
          id: appRepeater
          model: Dock.State.itemsForOutput(root.screen.name)
          delegate: Item {
            id: appItem
            required property var modelData
            readonly property bool isSeparator: appItem.modelData.separator === true
            width: appItem.isSeparator ? 1 : Dock.State.iconSize + 4
            height: appViewport.height
            readonly property bool hovered: !appItem.isSeparator && iconHover.hovered

            Rectangle {
              visible: appItem.isSeparator
              width: 1
              height: Math.min(28, parent.height - 12)
              radius: 1
              anchors.centerIn: parent
              color: Qt.alpha(Shell.Theme.colors.text, 0.22)
            }

            Rectangle {
              anchors.fill: iconFrame
              visible: !appItem.isSeparator
              radius: 13
              color: appItem.hovered ? Shell.Theme.sidebarHoverFill : "transparent"
              Behavior on color { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
            }
            Item {
              id: iconFrame
              visible: !appItem.isSeparator
              width: Dock.State.iconSize + (Dock.State.magnification && appItem.hovered ? 5 : 0)
              height: width
              anchors.horizontalCenter: parent.horizontalCenter
              y: Dock.State.magnification && appItem.hovered ? 1 : 3
              Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
              Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
              IconImage {
                anchors.fill: parent
                source: appItem.isSeparator ? "" : (appItem.modelData.iconSource || "")
                asynchronous: true
                smooth: true
              }
            }
            Rectangle {
              visible: !appItem.isSeparator && appItem.modelData.running
              width: appItem.modelData.focused ? 12 : 5
              height: 4
              radius: 2
              anchors.horizontalCenter: parent.horizontalCenter
              y: Dock.State.iconSize + 10
              color: Shell.Theme.colors.accent
              opacity: appItem.modelData.focused ? 1 : 0.65
              Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            }
            HoverHandler { id: iconHover; enabled: !appItem.isSeparator; cursorShape: Qt.PointingHandCursor }
            MouseArea {
              anchors.fill: parent
              enabled: !appItem.isSeparator
              acceptedButtons: Qt.LeftButton
              cursorShape: Qt.PointingHandCursor
              onClicked: Dock.State.activate(appItem.modelData.id)
            }
          }
        }
      }
      Shell.ScrollWheel { view: appViewport }
    }

    MouseArea {
      anchors.fill: parent
      z: 5
      acceptedButtons: Qt.RightButton
      onClicked: root.contextMenuOpen = !root.contextMenuOpen
    }

    HoverHandler {
      id: dockHover
      onHoveredChanged: {
        root.dockHovered = hovered;
        if (hovered) hideTimer.stop();
        else root.scheduleHide();
      }
    }
  }

  MouseArea {
    x: 0
    y: Dock.State.position === "top" ? 0 : Math.max(0, root.height - height)
    width: root.width
    height: 3
    enabled: Dock.State.autoHide
    hoverEnabled: true
    acceptedButtons: Qt.NoButton
    onEntered: root.reveal()
    onExited: root.scheduleHide()
  }

  PopupWindow {
    id: dockMenu
    anchor.window: root
    anchor.rect.x: Math.round(root.dockX + (root.dockWidth - width) / 2)
    anchor.rect.y: Dock.State.position === "bottom"
        ? Math.round(root.dockY - height - 8)
        : Math.round(root.dockY + root.dockHeight + 8)
    implicitWidth: 232
    implicitHeight: 100
    visible: root.contextMenuOpen
    grabFocus: true
    color: "transparent"
    onVisibleChanged: if (!visible && root.contextMenuOpen) root.contextMenuOpen = false

    Item {
      id: menuContent
      anchors.fill: parent
      opacity: dockMenu.visible ? 1 : 0
      scale: dockMenu.visible ? 1 : 0.96
      transformOrigin: Dock.State.position === "bottom" ? Item.Bottom : Item.Top
      Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
      Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

      Shell.Shadow {
        anchors.fill: menuBackground
        cornerRadius: menuBackground.radius
        shadows: Shell.PanelStyle.controlShadows
      }
      Rectangle {
        id: menuBackground
        anchors.fill: parent
        radius: 16
        color: Shell.PanelStyle.menuSurface
        border.width: 0.5
        border.color: Shell.PanelStyle.menuBorder
        antialiasing: true
      }

      Column {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 4

        Rectangle {
          width: parent.width
          height: 40
          radius: 11
          color: autoHideHover.hovered ? Shell.PanelStyle.menuRowHover : "transparent"
          HoverHandler { id: autoHideHover; cursorShape: Qt.PointingHandCursor }
          Text {
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            text: "Auto-hide"
            color: Shell.Theme.colors.text
            font.family: Shell.Theme.fontFamily
            font.pixelSize: 13
            font.weight: Font.Medium
          }
          Rectangle {
            id: autoHideTrack
            width: 34
            height: 18
            radius: 9
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            color: Dock.State.autoHide ? Shell.Theme.colors.accent : Qt.alpha(Shell.Theme.colors.text, 0.22)
            Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Rectangle {
              width: 12
              height: 12
              radius: 6
              y: 3
              x: Dock.State.autoHide ? parent.width - width - 3 : 3
              color: "#ffffff"
              Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            }
          }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              Dock.State.setValue("autoHide", !Dock.State.autoHide);
              root.contextMenuOpen = false;
            }
          }
        }

        Rectangle {
          width: parent.width
          height: 40
          radius: 11
          color: settingsHover.hovered ? Shell.PanelStyle.menuRowHover : "transparent"
          HoverHandler { id: settingsHover; cursorShape: Qt.PointingHandCursor }
          Text {
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            text: "⚙"
            color: Shell.Theme.colors.text
            opacity: 0.78
            font.family: Shell.Theme.fontFamily
            font.pixelSize: 18
          }
          Text {
            x: 38
            anchors.verticalCenter: parent.verticalCenter
            text: "Open Dock Settings"
            color: Shell.Theme.colors.text
            font.family: Shell.Theme.fontFamily
            font.pixelSize: 13
            font.weight: Font.Medium
          }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              root.contextMenuOpen = false;
              Settings.State.opened = true;
            }
          }
        }
      }
    }
  }

  Connections {
    target: Dock.State
    function onAutoHideChanged() {
      if (!Dock.State.autoHide) {
        root.edgeHovered = false;
        hideTimer.stop();
      }
    }
  }
}