import QtQuick
import QtQuick.Controls

Dialog {
    id: root

    // The control that opened this dialog. Keyboard focus returns here on close.
    property Item opener: null

    // Preferred first control for keyboard and assistive-technology users.
    property Item initialFocusItem: null

    // Optional standard button to focus when there is no editable first control.
    // Destructive confirmations should normally use Dialog.No or Dialog.Cancel.
    property int initialStandardButton: 0

    focus: true

    function focusInitialControl() {
        if (initialFocusItem && initialFocusItem.visible && initialFocusItem.enabled) {
            initialFocusItem.forceActiveFocus(Qt.TabFocusReason)
            return
        }
        if (initialStandardButton) {
            const button = standardButton(initialStandardButton)
            if (button)
                button.forceActiveFocus(Qt.TabFocusReason)
        }
    }

    function restoreOpenerFocus() {
        if (opener && opener.visible && opener.enabled)
            opener.forceActiveFocus(Qt.TabFocusReason)
    }

    Connections {
        target: root
        function onOpened() { Qt.callLater(function() { root.focusInitialControl() }) }
        function onClosed() { Qt.callLater(function() { root.restoreOpenerFocus() }) }
    }
}
