// The panel a BarItem drops when it is clicked, set as that item's `popup`.

AnchoredPopup {
    id: root

    dismissable: true
    onDismissed: (root.anchorItem as BarItem).popupOpen = false
}
