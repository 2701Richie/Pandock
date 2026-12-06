pragma Singleton
import QtQuick
import Quickshell
Singleton {
  id: root
  property bool opened: false
  function open() { opened = true; }
  function close() { opened = false; }
}