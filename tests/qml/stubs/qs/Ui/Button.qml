import QtQuick

Rectangle {
  property string text: ""
  property color foreground: "white"
  signal clicked()

  implicitWidth: label.implicitWidth + 16
  implicitHeight: label.implicitHeight + 8
  color: "transparent"
  border.color: foreground
  border.width: 1

  Text {
    id: label
    anchors.centerIn: parent
    text: parent.text
    color: parent.foreground
  }

  MouseArea {
    anchors.fill: parent
    onClicked: parent.clicked()
  }
}
