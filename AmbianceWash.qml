import QtQuick
import QtQuick.Shapes
import qs.Commons

Item {
  id: root

  property var wash: ({ r: 0.55, g: 0.38, b: 0.28, intensity: 0.06, playing: false, fields: [] })
  property bool motion: false

  readonly property real red: wash && wash.r !== undefined ? wash.r : 0.55
  readonly property real green: wash && wash.g !== undefined ? wash.g : 0.38
  readonly property real blue: wash && wash.b !== undefined ? wash.b : 0.28
  readonly property real intensity: wash && wash.intensity !== undefined ? wash.intensity : 0.06
  readonly property bool live: !!(wash && wash.playing)
  readonly property var fields: wash && wash.fields ? wash.fields : []

  clip: true

  Rectangle {
    anchors.fill: parent
    color: Qt.rgba(root.red, root.green, root.blue, 1)
    opacity: 0.1 + root.intensity * (root.live ? 0.32 : 0.14)

    Behavior on color {
      ColorAnimation { duration: Style.duration(700); easing.type: Easing.InOutSine }
    }
    Behavior on opacity {
      NumberAnimation { duration: Style.duration(480); easing.type: Easing.OutCubic }
    }
  }

  WashBlob {
    restX: parent.width * -0.08
    restY: parent.height * -0.18
    blobWidth: parent.width * 0.92
    blobHeight: parent.height * 0.62
    phase: 0.12
    field: root.fields[0] || null
    fallbackRed: root.red
    fallbackGreen: root.green
    fallbackBlue: root.blue
    energy: root.intensity
    live: root.live
    motion: root.motion
  }

  WashBlob {
    restX: parent.width * 0.38
    restY: parent.height * 0.18
    blobWidth: parent.width * 0.78
    blobHeight: parent.height * 0.55
    phase: 0.47
    field: root.fields[1] || null
    fallbackRed: root.red
    fallbackGreen: root.green
    fallbackBlue: root.blue
    energy: root.intensity * 0.85
    live: root.live
    motion: root.motion
  }

  WashBlob {
    restX: parent.width * -0.12
    restY: parent.height * 0.48
    blobWidth: parent.width * 0.86
    blobHeight: parent.height * 0.58
    phase: 0.81
    field: root.fields[2] || null
    fallbackRed: root.red
    fallbackGreen: root.green
    fallbackBlue: root.blue
    energy: root.intensity * 0.7
    live: root.live
    motion: root.motion
  }

  component WashBlob: Item {
    id: blob

    property real restX: 0
    property real restY: 0
    property real blobWidth: 120
    property real blobHeight: 120
    property real phase: 0
    property var field: null
    property real fallbackRed: 0.55
    property real fallbackGreen: 0.38
    property real fallbackBlue: 0.28
    property real energy: 0.1
    property bool live: false
    property bool motion: false
    property real wander: 0
    property real pulse: 1

    readonly property real fieldRed: field ? field.r : fallbackRed
    readonly property real fieldGreen: field ? field.g : fallbackGreen
    readonly property real fieldBlue: field ? field.b : fallbackBlue
    readonly property real travel: live ? Math.max(22, width * 0.12) : Math.max(10, width * 0.05)
    readonly property real weight: field && field.weight ? field.weight : energy

    x: restX + Math.cos((wander + phase) * Math.PI * 2) * travel
    y: restY + Math.sin((wander + phase * 1.6) * Math.PI * 2) * travel * 0.7
    width: blobWidth
    height: blobHeight
    opacity: (0.28 + energy * 0.48) * (0.55 + weight * 0.4) * pulse
    visible: opacity > 0.02
    scale: pulse

    Behavior on opacity {
      NumberAnimation { duration: Style.duration(420); easing.type: Easing.OutCubic }
    }

    NumberAnimation on wander {
      running: blob.motion && blob.energy > 0.04 && Style.duration(1000) > 0
      from: 0
      to: 1
      duration: Style.duration(blob.live ? 7200 : 14000)
      loops: Animation.Infinite
    }

    SequentialAnimation on pulse {
      running: blob.motion && blob.live && Style.duration(1000) > 0
      loops: Animation.Infinite
      NumberAnimation { to: 1.06; duration: Style.duration(2200 + blob.phase * 500); easing.type: Easing.InOutSine }
      NumberAnimation { to: 0.94; duration: Style.duration(2600 + blob.phase * 400); easing.type: Easing.InOutSine }
    }

    onLiveChanged: if (!live) pulse = 1

    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        strokeWidth: 0
        fillGradient: RadialGradient {
          centerX: blob.width / 2
          centerY: blob.height / 2
          centerRadius: Math.max(blob.width, blob.height) / 2
          focalX: centerX
          focalY: centerY

          GradientStop {
            position: 0
            color: Qt.rgba(blob.fieldRed, blob.fieldGreen, blob.fieldBlue, 0.88)
          }
          GradientStop {
            position: 0.42
            color: Qt.rgba(blob.fieldRed, blob.fieldGreen, blob.fieldBlue, 0.36)
          }
          GradientStop {
            position: 1
            color: Qt.rgba(blob.fieldRed, blob.fieldGreen, blob.fieldBlue, 0)
          }
        }

        startX: 0
        startY: 0
        PathLine { x: blob.width; y: 0 }
        PathLine { x: blob.width; y: blob.height }
        PathLine { x: 0; y: blob.height }
        PathLine { x: 0; y: 0 }
      }
    }
  }
}
