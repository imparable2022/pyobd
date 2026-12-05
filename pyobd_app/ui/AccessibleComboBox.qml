import QtQuick
import QtQuick.Controls

ComboBox {
    id: root
    property string accessibleName: ""
    property string accessibleDescription: ""
    readonly property bool optionsOpen: popup.visible

    // Non-editable Qt combo boxes can expose a child edit without a value
    // on the parent. Keep the selected text on the control people focus.
    Accessible.name: accessibleName + (currentText.length
        ? (accessibleName.length ? ", " : "") + currentText : "")
    Accessible.description: accessibleDescription
    activeFocusOnTab: enabled
    Accessible.focusable: enabled
    Accessible.focused: activeFocus

    function announceCurrentText() {
        // Bundled Windows Qt supports notifications; older Qt still exposes
        // the current text as part of the accessible name.
        if (Qt.platform.os === "windows" && activeFocus && currentText.length
                && typeof Accessible.announce === "function")
            Accessible.announce(currentText)
    }

    Connections {
        target: root
        function onActivated() { Qt.callLater(root.announceCurrentText) }
    }

    Shortcut {
        sequence: "Alt+Down"
        enabled: root.enabled && root.visible && root.activeFocus && !root.popup.visible
        onActivated: if (root.count) root.popup.open()
    }

    Shortcut {
        sequence: "Alt+Up"
        context: Qt.ApplicationShortcut
        enabled: root.enabled && root.visible && root.popup.visible
        onActivated: root.popup.close()
    }
}
