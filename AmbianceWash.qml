import QtQuick
import QtQuick.Shapes
import qs.Commons

// Soft atmospheric glow concentrated behind the top of the panel.
// Fades gently into the dark Omarchy popup surface instead of tinting the whole card.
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

  // Subtle top-down veil that fades to transparent well above the middle.
  Rectangle {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    height: Math.min(parent.height * 0.45, Style.space(220))
    opacity: root.live ? (0.10 + root.intensity * 0.14) : (0.04 + root.intensity * 0.06)
    visible: opacity > 0.01

    gradient: Gradient {
      GradientStop { position: 0.0; color: Qt.rgba(root.red, root.green, root.blue, 1) }
      GradientStop { position: 0.55; color: Qt.rgba(root.red, root.green, root.blue, 0.28) }
      GradientStop { position: 1.0; color: Qt.rgba(root.red, root.green, root.blue, 0) }
    }

    Behavior on opacity {
      NumberAnimation { duration: Style.duration(420); easing.type: Easing.OutCubic }
    }
  }

  WashBlob {
    restX: parent.width * -0.14
    restY: parent.height * -0.22
    blobWidth: parent.width * 0.85
    blobHeight: parent.height * 0.42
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
    restX: parent.width * 0.34
    restY: parent.height * -0.18
    blobWidth: parent.width * 0.78
    blobHeight: parent.height * 0.38
    phase: 0.47
    field: root.fields[1] || null
    fallbackRed: root.red
    fallbackGreen: root.green
    fallbackBlue: root.blue
    energy: root.intensity * 0.82
    live: root.live
    motion: root.motion
  }

  WashBlob {
    restX: parent.width * 0.08
    restY: parent.height * -0.06
    blobWidth: parent.width * 0.72
    blobHeight: parent.height * 0.32
    phase: 0.81
    field: root.fields[2] || null
    fallbackRed: root.red
    fallbackGreen: root.green
    fallbackBlue: root.blue
    energy: root.intensity * 0.65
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
    readonly property real travel: live ? Math.max(16, width * 0.12) : Math.max(8, width * 0.05)
    readonly property real weight: field && field.weight ? field.weight : energy

    x: restX + Math.cos((wander + phase) * Math.PI * 2) * travel
    y: restY + Math.sin((wander + phase * 1.6) * Math.PI * 2) * travel * 0.6
    width: blobWidth
    height: blobHeight
    opacity: (live ? 0.14 + energy * 0.16 : 0.06 + energy * 0.08) * (0.55 + weight * 0.45) * pulse
    visible: opacity > 0.015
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
      NumberAnimation { to: 1.05; duration: Style.duration(2200 + blob.phase * 500); easing.type: Easing.InOutSine }
      NumberAnimation { to: 0.95; duration: Style.duration(2600 + blob.phase * 400); easing.type: Easing.InOutSine }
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
            color: Qt.rgba(blob.fieldRed, blob.fieldGreen, blob.fieldBlue, 0.85)
          }
          GradientStop {
            position: 0.45
            color: Qt.rgba(blob.fieldRed, blob.fieldGreen, blob.fieldBlue, 0.28)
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
