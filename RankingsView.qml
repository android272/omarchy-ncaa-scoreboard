import QtQuick
import qs.Commons
import qs.Ui as Ui

// Current polls, dropped into the panel's Flickable page. The first choice is
// a combined list of every ranked team; the rest are the individual polls.
Column {
  id: root

  property color ink: "#cacccc"
  property Flickable scrollView: null
  property var polls: []
  property var teamIds: []
  property string selectedPollId: ""
  property bool loading: false
  property bool failed: false

  signal pollSelected(string pollId)
  signal reload()

  width: parent ? parent.width : 0
  spacing: Style.space(10)

  function currentPoll() {
    var list = root.polls || []
    for (var i = 0; i < list.length; i++) {
      if (list[i] && list[i].id === root.selectedPollId) return list[i]
    }
    return list.length ? list[0] : null
  }

  function updatedText(iso) {
    var when = new Date(iso)
    if (isNaN(when.getTime())) return ""
    return "Updated " + Qt.formatDateTime(when, "MMM d")
  }

  function isFollowed(entry) {
    if (!entry || !entry.team || entry.team.id == null) return false
    var id = String(entry.team.id)
    var ids = root.teamIds || []
    for (var i = 0; i < ids.length; i++) {
      if (String(ids[i]) === id) return true
    }
    return false
  }

  readonly property var poll: currentPoll()
  readonly property string updatedLabel: root.poll ? updatedText(root.poll.updated) : ""
  readonly property Item headerItem: header
  readonly property Flickable listView: rankingsList
  readonly property Item footerItem: footer

  onVisibleChanged: {
    if (visible && scrollView) scrollView.contentY = 0
    if (visible) rankingsList.contentY = 0
  }

  onSelectedPollIdChanged: rankingsList.contentY = 0

  // The poll buttons and status stay put while the teams scroll.
  Column {
    id: header
    width: parent.width
    spacing: root.spacing

    Flow {
      width: parent.width
      spacing: Style.space(6)
      visible: root.polls.length > 1

      Repeater {
        model: root.polls.length

        delegate: Rectangle {
          required property int index
          readonly property var choice: root.polls[index]
          readonly property bool selected: choice && choice.id === root.selectedPollId

          width: Math.max(Style.space(56), label.implicitWidth + Style.space(20))
          height: Style.space(28)
          radius: Style.cornerRadius
          color: selected ? Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.14) : "transparent"
          border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, selected ? 0.5 : 0.25)
          border.width: 1

          Text {
            id: label
            anchors.centerIn: parent
            text: choice ? choice.shortName : ""
            color: root.ink
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
            font.bold: selected
          }

          MouseArea {
            anchors.fill: parent
            onClicked: if (choice) root.pollSelected(choice.id)
          }
        }
      }
    }

    Text {
      width: parent.width
      visible: root.loading && !root.polls.length
      text: "Loading rankings…"
      color: root.ink
      opacity: 0.7
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }

    Text {
      width: parent.width
      visible: root.failed && !root.polls.length && !root.loading
      text: "Couldn't load the rankings."
      color: root.ink
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      wrapMode: Text.WordWrap
    }

    Ui.Button {
      visible: root.failed && !root.loading
      text: "Try again"
      foreground: root.ink
      onClicked: root.reload()
    }

    Text {
      width: parent.width
      visible: !root.loading && !root.failed && root.poll !== null && !root.poll.ranks.length
      text: "No rankings available right now."
      color: root.ink
      opacity: 0.7
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      wrapMode: Text.WordWrap
    }
  }

  Flickable {
    id: rankingsList
    width: parent.width
    // The panel gives the rankings tab a fixed height, so fill what is left
    // between the header and the footer instead of letting the outer scroller
    // move them.
    height: root.visible && root.scrollView
      ? Math.max(Style.space(120), root.scrollView.height - header.implicitHeight - root.spacing
        - (footer.visible ? footer.implicitHeight + root.spacing : 0))
      : Style.space(240)
    contentWidth: width
    contentHeight: rows.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height

    Column {
      id: rows
      width: parent.width
      spacing: root.spacing

      Repeater {
        model: root.poll ? root.poll.ranks.length : 0

        delegate: RankingRow {
          required property int index
          entry: root.poll.ranks[index]
          combined: root.selectedPollId === "all" || root.selectedPollId === ""
          followed: root.isFollowed(entry)
          ink: root.ink
        }
      }
    }
  }

  Text {
    id: footer
    width: parent.width
    horizontalAlignment: Text.AlignHCenter
    visible: root.updatedLabel !== ""
    text: root.updatedLabel
    color: root.ink
    opacity: 0.6
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }
}
