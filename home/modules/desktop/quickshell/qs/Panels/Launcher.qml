pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.Common
import qs.Ui

Overlay {
    id: root

    readonly property alias query: input.text

    readonly property int cardWidth: 620
    readonly property int cardPadding: 16
    readonly property int rowHeight: Math.round(Theme.popupFontSize * 3)
    readonly property int iconSize: Math.round(rowHeight * 0.6)
    readonly property int searchHeight: rowHeight + 8
    readonly property int maxRows: 8
    // Below this a subsequence matches half the menu.
    readonly property int fuzzyMinLength: 3

    // Sorted and lowercased here, because this only changes when something is
    // installed or removed, so a keystroke never sorts the whole menu: the
    // ranks below are buckets, and each one keeps this order.
    readonly property var entries: DesktopEntries.applications.values.filter(entry => !entry.noDisplay).map(entry => {
        const name = entry.name.toLowerCase();
        return {
            entry,
            name,
            id: entry.id.toLowerCase(),
            words: name.split(/[\s\-_.]+/),
            rest: [entry.genericName, entry.comment, entry.id, (entry.command[0] ?? "").split("/").pop(), ...entry.keywords].join(" ").toLowerCase()
        };
    }).sort((a, b) => a.name.localeCompare(b.name))

    readonly property var results: {
        const tokens = root.query.toLowerCase().split(/\s+/).filter(token => token !== "");
        const needle = tokens.join(" ");
        const compact = tokens.join("");
        const buckets = [[], [], [], []];
        const fuzzy = [];
        root.entries.forEach((candidate, order) => {
            const rank = root.rank(candidate, needle, tokens);
            if (rank >= 0) {
                buckets[rank].push(candidate.entry);
                return;
            }
            if (compact.length < root.fuzzyMinLength)
                return;
            // The id is a fallback for names that do not say what runs, so a
            // tie goes to the entry whose name actually matched.
            const score = Math.min(root.fuzzy(candidate.name, compact), root.fuzzy(candidate.id, compact) + 1);
            if (score < Infinity)
                fuzzy.push({
                    entry: candidate.entry,
                    score,
                    order
                });
        });
        fuzzy.sort((a, b) => a.score - b.score || a.order - b.order);
        return [].concat(...buckets, fuzzy.map(hit => hit.entry));
    }

    // What someone typing a few letters means comes first: the name starting
    // with them, then every word typed starting a word of the name, then
    // appearing anywhere in it. Matching only through the description, id or
    // keywords ranks behind those, and -1 is left to the fuzzy match.
    function rank(candidate, needle, tokens) {
        if (tokens.every(token => candidate.name.includes(token))) {
            if (candidate.name.startsWith(needle))
                return 0;
            if (tokens.every(token => candidate.words.some(word => word.startsWith(token))))
                return 1;
            return 2;
        }

        const haystack = candidate.name + " " + candidate.rest;
        return tokens.every(token => haystack.includes(token)) ? 3 : -1;
    }

    // The letters in order with gaps allowed, as fzf does: Infinity when they
    // are not there, otherwise lower is better -- every skipped character
    // costs one, and so does a letter that does not start a word.
    function fuzzy(text, needle) {
        let score = 0;
        let at = -1;
        for (const letter of needle) {
            const next = text.indexOf(letter, at + 1);
            if (next < 0)
                return Infinity;
            score += next - at - 1;
            if (next > 0 && !/[\s\-_.]/.test(text[next - 1]))
                score += 1;
            at = next;
        }
        return score;
    }

    function launch() {
        const entry = root.results[list.currentIndex];
        // Nothing matched, so there is nothing to launch and no reason to
        // close: the query is a typo the user still wants to correct.
        if (!entry)
            return;
        Cmd.launch(entry);
        Shell.launcherOpen = false;
    }

    shown: Shell.launcherOpen
    onDismissed: Shell.launcherOpen = false
    onShownChanged: {
        if (!shown)
            return;
        input.clear();
        list.currentIndex = 0;
        list.positionViewAtBeginning();
        input.forceActiveFocus();
    }

    // The overlay centres what it is given, so this reserves the height of a
    // full list and keeps it: a card that shrank with the results would drag
    // the search box down the screen as you typed.
    Item {
        implicitWidth: root.cardWidth
        implicitHeight: root.searchHeight + root.maxRows * root.rowHeight

        Rectangle {
            anchors.top: parent.top
            width: parent.width
            height: root.searchHeight + (root.results.length > 0 ? list.height : root.rowHeight)
            color: Theme.background
            border.width: 1
            border.color: Theme.border
            radius: Theme.popupRadius

            // Keeps clicks on the card from reaching the dismissing backdrop.
            MouseArea {
                anchors.fill: parent
            }

            Item {
                id: search

                width: parent.width
                height: root.searchHeight

                TextInput {
                    id: input

                    anchors.fill: parent
                    anchors.leftMargin: root.cardPadding
                    anchors.rightMargin: root.cardPadding
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.text
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.background
                    font.family: Theme.popupFontFamily
                    font.pointSize: Theme.popupFontSize + 2
                    clip: true
                    focus: true

                    Keys.onDownPressed: list.incrementCurrentIndex()
                    Keys.onUpPressed: list.decrementCurrentIndex()
                    Keys.onReturnPressed: root.launch()
                    Keys.onEnterPressed: root.launch()
                    Keys.onTabPressed: list.incrementCurrentIndex()
                    Keys.onBacktabPressed: list.decrementCurrentIndex()
                    Keys.onPressed: event => {
                        if (event.modifiers !== Qt.ControlModifier)
                            return;
                        if (event.key === Qt.Key_N)
                            list.incrementCurrentIndex();
                        else if (event.key === Qt.Key_P)
                            list.decrementCurrentIndex();
                        else
                            return;
                        event.accepted = true;
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: input.text === ""
                        text: "Search applications"
                        color: Theme.muted
                        font: input.font
                    }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: Theme.border
                }
            }

            PopupText {
                y: search.height
                width: parent.width
                height: root.rowHeight
                visible: root.results.length === 0
                leftPadding: root.cardPadding
                verticalAlignment: Text.AlignVCenter
                text: "No matches"
                color: Theme.muted
            }

            ListView {
                id: list

                y: search.height
                width: parent.width
                height: Math.min(root.results.length, root.maxRows) * root.rowHeight
                // Replacing the model puts the selection and the view back on
                // the first row by itself, so a new result set needs no reset.
                model: root.results
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                // Keeps the keyboard cursor on screen once the list is longer
                // than the eight rows the popup shows.
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

                delegate: Rectangle {
                    id: row

                    required property var modelData
                    required property int index

                    width: list.width
                    height: root.rowHeight
                    color: row.ListView.isCurrentItem ? Theme.hover : "transparent"

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: root.cardPadding
                        anchors.rightMargin: root.cardPadding
                        spacing: 12

                        IconImage {
                            anchors.verticalCenter: parent.verticalCenter
                            source: Quickshell.iconPath(row.modelData.icon, "application-x-executable")
                            implicitSize: root.iconSize
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - parent.spacing - root.iconSize

                            PopupText {
                                width: parent.width
                                text: row.modelData.name
                                elide: Text.ElideRight
                            }

                            PopupText {
                                width: parent.width
                                visible: text !== ""
                                text: row.modelData.genericName || row.modelData.comment
                                color: Theme.muted
                                font.pointSize: Theme.popupLabelFontSize
                                elide: Text.ElideRight
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        // Only a pointer that actually moved picks a row.
                        // Plain enter also fires when the list scrolls under a
                        // still pointer, which dragged the selection back under
                        // the mouse on every arrow key.
                        onPositionChanged: list.currentIndex = row.index
                        onClicked: {
                            list.currentIndex = row.index;
                            root.launch();
                        }
                    }
                }
            }
        }
    }
}
