pragma Singleton
import QtQuick
import Quickshell
Singleton {
  readonly property string primary: Quickshell.screens.length ? Quickshell.screens[0].name : ""
}