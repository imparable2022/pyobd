"""Expose the sidebar's actual selection through Qt's supported selection API."""

from PySide6.QtCore import QPointF, QRect, QTimer, Qt, qVersion
from PySide6.QtGui import QAccessible, QAccessibleAnnouncementEvent, QAccessibleEvent, QAccessibleObject
from PySide6.QtQuick import QQuickItem

try:
    from PySide6.QtGui import QAccessibleSelectionInterface
except ImportError:  # Older PySide packages do not bind the selection interface.
    QAccessibleSelectionInterface = None


def supported():
    return QAccessibleSelectionInterface is not None and tuple(
        int(part) for part in qVersion().split(".")[:2]
    ) >= (6, 12)


if QAccessibleSelectionInterface is not None:

    class SidebarSelection(QAccessibleSelectionInterface):
        def __init__(self, item):
            super().__init__()
            self._item = item

        def isSelected(self, child):
            obj = child.object() if child is not None else None
            return obj is not None and obj in tab_items(self._item) and child.state().selected

        def selectedItems(self):
            children = [QAccessible.queryAccessibleInterface(x) for x in tab_items(self._item)]
            return [child for child in children if child is not None and child.state().selected]

        def selectedItemCount(self):
            return len(self.selectedItems())

        def selectedItem(self, index):
            children = self.selectedItems()
            return children[index] if 0 <= index < len(children) else None

        def select(self, child):
            obj = child.object() if child is not None else None
            if obj is None or obj not in tab_items(self._item) or child.state().disabled:
                return False
            obj.activateTab()
            return self.isSelected(child)

        def unselect(self, child):
            return False  # Opening another section replaces the current selection.

        def selectAll(self):
            return False

        def clear(self):
            return False


def tab_items(item):
    content = item.property("contentItem")
    if content is None:
        return []
    return sorted(
        (child for child in content.childItems()
         if child.objectName() == "pyobdNavigationTab" and child.isVisible()),
        key=lambda child: child.property("tabOrder"),
    )


class AccessibleSidebar(QAccessibleObject):
    def __init__(self, item, parent_object):
        super().__init__(item)
        self._selection = SidebarSelection(item)
        self._parent_object = parent_object

    def interface_cast(self, kind):
        if kind == QAccessible.InterfaceType.SelectionInterface:
            return self._selection
        return None

    def role(self):
        return QAccessible.Role.PageTabList

    def state(self):
        state = QAccessible.State()
        state.invisible = not self.object().isVisible()
        state.disabled = not self.object().isEnabled()
        return state

    def text(self, kind):
        return self.object().property("tabListName") if kind == QAccessible.Text.Name else ""

    def rect(self):
        item = self.object()
        return QRect(item.mapToGlobal(QPointF()).toPoint(), item.size().toSize())

    def window(self):
        return self.object().window()

    def childAt(self, x, y):
        for index in range(self.childCount() - 1, -1, -1):
            child = self.child(index)
            if child is not None and child.rect().contains(x, y):
                return child
        return None

    def parent(self):
        return QAccessible.queryAccessibleInterface(self._parent_object)

    def childCount(self):
        return len(tab_items(self.object()))

    def child(self, index):
        children = tab_items(self.object())
        return QAccessible.queryAccessibleInterface(children[index]) if 0 <= index < len(children) else None

    def indexOfChild(self, child):
        obj = child.object() if child is not None else None
        return next((i for i, item in enumerate(tab_items(self.object())) if item == obj), -1)


def install_sidebar(window):
    """Replace only this accessibility interface, before the window is exposed."""
    if not supported():
        return
    item = window.findChild(QQuickItem, "pyobdNavigationTabList")
    if item is None:
        return
    old = QAccessible.queryAccessibleInterface(item)
    old_parent = old.parent() if old is not None else None
    parent_object = old_parent.object() if old_parent is not None else window
    if old is not None:
        QAccessible.deleteAccessibleInterface(QAccessible.uniqueId(old))
    # Keep the Python virtual overrides reachable for the lifetime of this window.
    window._pyobd_sidebar_accessible = AccessibleSidebar(item, parent_object or window)
    QAccessible.registerAccessibleInterface(window._pyobd_sidebar_accessible)

    def report_selection(tab):
        child = QAccessible.queryAccessibleInterface(tab)
        if child is not None and child.state().selected:
            # Qt's Windows bridge converts SelectionAdd to ElementSelected.
            # This reports a real selection change without pretending focus moved.
            QAccessible.updateAccessibility(QAccessibleEvent(tab, QAccessible.Event.SelectionAdd))

    def report_keyboard_return(tab, message):
        def announce():
            child = QAccessible.queryAccessibleInterface(tab)
            if child is None or not child.state().focused or not child.state().selected:
                return
            reason = tab.property("focusReason")
            if reason not in (Qt.FocusReason.TabFocusReason, Qt.FocusReason.BacktabFocusReason, 1, 2):
                return
            QAccessible.updateAccessibility(QAccessibleAnnouncementEvent(window, message))

        # Respond after Windows has processed the real keyboard focus change.
        QTimer.singleShot(120, tab, announce)

    item.tabOpened.connect(report_selection)
    if hasattr(item, "selectedTabFocused"):
        item.selectedTabFocused.connect(report_keyboard_return)
