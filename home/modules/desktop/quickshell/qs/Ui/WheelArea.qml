import QtQuick

// A wheel click is 120 units, but a touchpad streams 12 per pixel in many small
// events, so travel is summed up and a touchpad has to cover 50px for a step.
MouseArea {
    id: root

    property int travel: 0

    signal stepped(int direction)

    onWheel: event => {
        const delta = event.angleDelta.y;
        const notch = event.phase === Qt.NoScrollPhase ? 120 : 600;

        root.travel = root.travel * delta < 0 ? delta : root.travel + delta;
        if (Math.abs(root.travel) < notch)
            return;

        const direction = Math.sign(root.travel);
        root.travel %= notch;
        root.stepped(direction);
    }
}
