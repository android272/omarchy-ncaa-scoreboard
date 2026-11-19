pragma Singleton
import QtQuick

QtObject {
  readonly property QtObject font: QtObject {
    property string family: "sans-serif"
    property int bodySmall: 11
    property int body: 13
    property int title: 16
  }
  property int cornerRadius: 6
  function space(n) { return 4 * n }
}
