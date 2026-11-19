pragma Singleton
import QtQuick

QtObject {
  readonly property QtObject font: QtObject {
    property string family: "sans-serif"
    property int bodySmall: 11
    property int body: 12
    property int title: 14
  }
  property int cornerRadius: 6
  function space(n) {
    var px = Math.round(Number(n) || 0)
    return px > 0 ? px : 0
  }
}
