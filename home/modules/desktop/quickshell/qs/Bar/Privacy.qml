pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import qs.Ui

// Microphone, camera and screen capture, each shown only while it is actually
// happening.
Row {
    id: root

    spacing: 4
    // Nothing being captured means no widget at all, so the bar row does not
    // keep a gap for it.
    visible: Capture.micStreams.length > 0 || Capture.cameraActive || Capture.castActive

    function appName(node) {
        return node.properties["application.name"] || node.description || node.name;
    }

    // The three read as one warning rather than as three more glyphs in the row.
    component Indicator: BarItem {
        background: Theme.urgent
        color: Theme.background
    }

    Indicator {
        active: Capture.micStreams.length > 0
        text: ""
        tooltip: "Microphone in use\n" + Capture.micStreams.map(n => root.appName(n)).join("\n")
    }

    Indicator {
        active: Capture.cameraActive
        text: ""
        tooltip: ["Camera in use", Capture.cameraUsers].filter(l => l).join("\n")
    }

    Indicator {
        active: Capture.castActive
        text: "󰍺"
        tooltip: {
            const who = Capture.castDepth > 1 ? "Screen is being captured (" + Capture.castDepth + " clients)" : "Screen is being captured";
            return Capture.castTarget !== "" ? who + "\n" + Capture.castTarget : who;
        }
    }
}
