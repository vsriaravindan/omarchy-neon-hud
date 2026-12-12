import QtQuick 2.0
import SddmComponents 2.0

// Neon HUD login: neon grid backdrop, HUD frame, wordmark, and a passphrase
// field in the same language as the shell. Based on Omarchy's minimal greeter.
Rectangle {
  id: root
  width: 640
  height: 480
  color: "#05070f"

  property string currentUser: userModel.lastUser
  property bool loginFailed: false
  property string clock: ""
  property int sessionIndex: {
    for (var i = 0; i < sessionModel.rowCount(); i++) {
      var name = (sessionModel.data(sessionModel.index(i, 0), Qt.DisplayRole) || "").toString()
      if (name.indexOf("uwsm") !== -1)
        return i
    }
    return sessionModel.lastIndex
  }
  property string sessionName: {
    if (sessionIndex < 0 || sessionIndex >= sessionModel.rowCount())
      return ""
    var value = sessionModel.data(sessionModel.index(sessionIndex, 0), Qt.DisplayRole)
    return value ? value.toString() : ""
  }

  Timer {
    interval: 1000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.clock = Qt.formatTime(new Date(), "HH:mm:ss")
  }

  Connections {
    target: sddm
    function onLoginFailed() {
      root.loginFailed = true
      password.text = ""
      password.focus = true
    }
    function onLoginSucceeded() {
      root.loginFailed = false
    }
  }

  // ---------------------------------------------------------------- backdrop
  Image {
    anchors.fill: parent
    source: "background.png"
    fillMode: Image.PreserveAspectCrop
    smooth: true
  }

  Rectangle {
    anchors.fill: parent
    color: "#03060c"
    opacity: 0.42
  }

  // Scanlines every 4px, faint enough to keep text crisp.
  Item {
    anchors.fill: parent

    Repeater {
      model: Math.floor(root.height / 4)

      Rectangle {
        width: root.width
        height: 1
        y: index * 4
        color: "#00e5ff"
        opacity: 0.035
      }
    }
  }

  // ---------------------------------------------------------------- HUD frame
  Rectangle {
    anchors.fill: parent
    anchors.margins: 16
    color: "transparent"
    border.color: "#00e5ff"
    border.width: 1
    opacity: 0.45
  }

  Item {
    id: brackets
    anchors.fill: parent
    anchors.margins: 16

    Repeater {
      model: [
        { right: false, bottom: false },
        { right: true, bottom: false },
        { right: false, bottom: true },
        { right: true, bottom: true }
      ]

      Item {
        width: 26
        height: 26
        x: modelData.right ? brackets.width - width : 0
        y: modelData.bottom ? brackets.height - height : 0

        Rectangle {
          width: 26
          height: 2
          color: "#00e5ff"
          opacity: 0.85
          y: modelData.bottom ? 24 : 0
        }

        Rectangle {
          width: 2
          height: 26
          color: "#00e5ff"
          opacity: 0.85
          x: modelData.right ? 24 : 0
        }
      }
    }
  }

  // ---------------------------------------------------------------- HUD readouts
  Text {
    anchors.left: parent.left
    anchors.leftMargin: 38
    anchors.top: parent.top
    anchors.topMargin: 30
    text: "ARCH LINUX // NEON HUD"
    color: "#00e5ff"
    font.family: "JetBrainsMono Nerd Font"
    font.pixelSize: 11
    font.letterSpacing: 3
    opacity: 0.85
  }

  Text {
    anchors.right: parent.right
    anchors.rightMargin: 38
    anchors.top: parent.top
    anchors.topMargin: 30
    text: root.clock
    color: "#8df9ff"
    font.family: "JetBrainsMono Nerd Font"
    font.pixelSize: 11
    font.letterSpacing: 2
    opacity: 0.8
  }

  Image {
    id: hudRing
    source: "ring.png"
    width: Math.min(root.width * 0.52, 520)
    height: width
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.verticalCenter: parent.verticalCenter
    anchors.verticalCenterOffset: -46
    opacity: 0.14
    smooth: true

    RotationAnimation on rotation {
      from: 0
      to: 360
      duration: 26000
      loops: Animation.Infinite
      running: true
    }
  }

  Image {
    id: sweep
    source: "scanline.png"
    width: root.width * 0.62
    height: 2
    anchors.horizontalCenter: parent.horizontalCenter
    y: root.height * 0.16
    opacity: 0.22

    NumberAnimation on y {
      from: root.height * 0.12
      to: root.height * 0.86
      duration: 4200
      loops: Animation.Infinite
      running: true
      easing.type: Easing.InOutSine
    }
  }

  // ---------------------------------------------------------------- centre
  Column {
    id: centre
    width: root.width * 0.72
    anchors.centerIn: parent
    spacing: 0

    Item {
      width: centre.width
      height: logo.height

      Image {
        id: logo
        anchors.horizontalCenter: parent.horizontalCenter
        source: "logo.png"
        width: Math.min(sourceSize.width, centre.width)
        height: sourceSize.width > 0 ? Math.round(width * sourceSize.height / sourceSize.width) : 0
        fillMode: Image.PreserveAspectFit

        SequentialAnimation on opacity {
          loops: Animation.Infinite
          running: true

          NumberAnimation { from: 0.86; to: 1.0; duration: 1600; easing.type: Easing.InOutSine }
          NumberAnimation { from: 1.0; to: 0.86; duration: 1600; easing.type: Easing.InOutSine }
        }
      }
    }

    Item {
      width: centre.width
      height: 42

      Text {
        anchors.centerIn: parent
        text: root.loginFailed ? "ACCESS DENIED — RETRY" : "AUTHENTICATE"
        color: root.loginFailed ? "#ff3b5c" : "#00e5ff"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 12
        font.letterSpacing: 5
      }
    }

    Item {
      width: centre.width
      height: 56

      Row {
        anchors.centerIn: parent
        spacing: 14

        Image {
          source: root.loginFailed ? "lock-failed.png" : "lock.png"
          width: 30
          height: 34
          fillMode: Image.PreserveAspectFit
          anchors.verticalCenter: parent.verticalCenter
        }

        Item {
          width: entry.width
          height: entry.height

          Image {
            id: entry
            source: root.loginFailed ? "entry-failed.png" : "entry.png"
            anchors.centerIn: parent
          }

          Row {
            anchors.left: parent.left
            anchors.leftMargin: 20
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5

            Repeater {
              model: Math.min(password.text.length, 21)

              Image {
                source: "bullet.png"
                width: 7
                height: 7
              }
            }
          }

          TextInput {
            id: password
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            verticalAlignment: TextInput.AlignVCenter
            echoMode: TextInput.Password
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 22
            font.letterSpacing: 5
            passwordCharacter: "\u2022"
            color: "transparent"
            selectionColor: "transparent"
            selectedTextColor: "transparent"
            cursorDelegate: Item {}
            focus: true

            onTextChanged: root.loginFailed = false

            Keys.onPressed: {
              if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                sddm.login(root.currentUser, password.text, root.sessionIndex)
                event.accepted = true
              }
            }
          }
        }
      }
    }

    Item {
      width: centre.width
      height: 40

      Text {
        anchors.centerIn: parent
        text: (root.currentUser || "user").toUpperCase()
          + (root.sessionName !== "" ? "  ·  " + root.sessionName.toUpperCase() : "")
        color: "#5b7396"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 10
        font.letterSpacing: 2
      }
    }
  }

  Text {
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 28
    text: "NEON GRID · SECURE SESSION"
    color: "#00e5ff"
    font.family: "JetBrainsMono Nerd Font"
    font.pixelSize: 9
    font.letterSpacing: 3
    opacity: 0.45
  }

  Component.onCompleted: password.forceActiveFocus()
}
