import QtQuick
import qs.Commons

// Scoreboard and schedule are two views of the same panel, not a one-way button.
Rectangle {
  id: root

  property string currentView: "game"
  property color ink: "#cacccc"

  signal scoreboardSelected()
  signal scheduleSelected()

  width: parent.width
  height: Style.space(34)
  implicitHeight: height
  radius: Style.cornerRadius
  color: "transparent"
  border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.22)
  border.width: 1

  Row {
    anchors.fill: parent
    spacing: 0

    Item {
      width: parent.width / 2
      height: parent.height

      Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, root.radius - 1)
        color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b,
          root.currentView === "game" ? 0.16 : 0)
      }

      Text {
        anchors.centerIn: parent
        text: "Scoreboard"
        color: root.ink
        opacity: root.currentView === "game" ? 1 : 0.6
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        font.bold: root.currentView === "game"
      }

      MouseArea {
        anchors.fill: parent
        onClicked: root.scoreboardSelected()
      }
    }

    Item {
      width: parent.width / 2
      height: parent.height

      Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, root.radius - 1)
        color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b,
          root.currentView === "schedule" ? 0.16 : 0)
      }

      Text {
        anchors.centerIn: parent
        text: "Schedule"
        color: root.ink
        opacity: root.currentView === "schedule" ? 1 : 0.6
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        font.bold: root.currentView === "schedule"
      }

      MouseArea {
        anchors.fill: parent
        onClicked: root.scheduleSelected()
      }
    }
  }
}
