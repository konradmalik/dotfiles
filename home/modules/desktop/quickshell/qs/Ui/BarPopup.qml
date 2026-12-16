import Quickshell.Hyprland

// The panel a BarItem drops when it is clicked, set as that item's `popup`.
AnchoredPopup {
    id: root

    // Clicking anywhere else closes the popup. The bar is whitelisted next to
    // the popup itself, so a click on the item that opened this still reaches
    // it and toggles the popup shut, rather than being swallowed as the click
    // that clears the grab -- the protocol leaves that delivery to the
    // compositor. It also means one popup replaces another: starting a second
    // grab clears the first.
    HyprlandFocusGrab {
        windows: root.parentWindow ? [root, root.parentWindow] : [root]
        active: root.visible
        onCleared: (root.anchorItem as BarItem).popupOpen = false
    }
}
