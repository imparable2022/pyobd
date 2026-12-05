"""Exercise Enter, number-pad Enter and Space using Qt keyboard events in demo.

Run from the project root with offscreen Qt and a disposable user profile.
"""
from pathlib import Path
import os

from PySide6.QtCore import QObject, QSettings, Qt, QUrl
from PySide6.QtGui import QAccessible, QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuickControls2 import QQuickStyle
from PySide6.QtTest import QTest

from pyobd_app.app_model import AppModel
from pyobd_app.i18n import Languages
from pyobd_app.tab_accessibility import install_sidebar, supported


def run(language):
    QQuickStyle.setStyle("Basic")
    app = QGuiApplication([])
    settings = QSettings("Fare Brothers, LLC", "pyOBD")
    settings.setValue("ui/language", language)
    settings.sync()
    languages = Languages(app)
    assert languages.install(app) == language
    model = AppModel(language=language)
    engine = QQmlApplicationEngine()
    engine.rootContext().setContextProperty("appModel", model)
    engine.rootContext().setContextProperty("languages", languages)
    engine.rootContext().setContextProperty("configureAccessibleSidebar", supported())
    engine.load(QUrl.fromLocalFile(str(Path("pyobd_app/ui/Main.qml").resolve())))
    assert engine.rootObjects()
    win = engine.rootObjects()[0]
    install_sidebar(win)
    win.show()
    win.requestActivate()

    def key(value, modifier=Qt.NoModifier):
        QTest.keyClick(win, value, modifier)
        QTest.qWait(25)

    def focus_tab(en, es, predicate=lambda item: True):
        name = es if language == "es" else en
        for _ in range(70):
            item = win.activeFocusItem()
            ax = QAccessible.queryAccessibleInterface(item) if item else None
            if ax and ax.role() == QAccessible.Role.PageTab and ax.text(QAccessible.Text.Name) == name and predicate(item):
                return item
            key(Qt.Key_Tab)
        raise AssertionError(f"Could not reach {name} by Tab")

    try:
        QTest.qWait(50)
        overview = focus_tab("Overview", "Vista general")
        assert QAccessible.queryAccessibleInterface(overview).state().selected, "Overview should be selected"
        dashboard = focus_tab("Dashboard", "Tablero")
        assert model.page == "Overview", "Tab alone must not change pages"
        assert QAccessible.queryAccessibleInterface(overview).state().selected, "Overview lost selection"
        assert not QAccessible.queryAccessibleInterface(dashboard).state().selected, "Focused Dashboard falsely selected"
        if supported():
            dashboard_ax = QAccessible.queryAccessibleInterface(dashboard)
            overview_ax = QAccessible.queryAccessibleInterface(overview)
            container = dashboard_ax.parent()
            assert container.role() == QAccessible.Role.PageTabList
            assert container.rect().isValid()
            assert container.window() == win
            assert container.parent().indexOfChild(container) >= 0
            assert container.indexOfChild(overview_ax) >= 0
            assert container.child(container.indexOfChild(overview_ax)).object() == overview
            selection = container.selectionInterface()
            assert selection is not None and selection.selectedItemCount() == 1
            assert selection.selectedItem(0).object() == overview
            assert selection.isSelected(overview_ax) and not selection.isSelected(dashboard_ax)
            assert dashboard_ax.state().focused and not overview_ax.state().focused
        key(Qt.Key_Return)
        assert model.page == "Dashboard"
        if supported():
            assert selection.isSelected(dashboard_ax) and not selection.isSelected(overview_ax)
            assert selection.select(overview_ax) and model.page == "Overview"
            assert selection.select(dashboard_ax) and model.page == "Dashboard"
        assert QAccessible.queryAccessibleInterface(dashboard).state().selected, "Dashboard did not become selected"
        assert not QAccessible.queryAccessibleInterface(overview).state().selected, "Overview still selected"
        focus_tab("Graphs", "Gráficos")
        key(Qt.Key_Return)
        assert model.page == "Graphs"
        focus_tab("Diagnostics", "Diagnóstico")
        key(Qt.Key_Enter, Qt.KeypadModifier)
        assert model.page == "Diagnostics"
        focus_tab("Settings", "Ajustes")
        key(Qt.Key_Space)
        assert model.page == "Settings"
        focus_tab("About", "Acerca de")
        key(Qt.Key_Return)
        assert model.settingsSection == "About"
        focus_tab("General", "General")
        key(Qt.Key_Space)
        assert model.settingsSection == "General"
        focus_tab("Readiness", "Monitores de emisiones")
        key(Qt.Key_Return)
        assert model.page == "Readiness"
        bar = win.findChild(QObject, "readinessTabs")
        assert bar and bar.property("currentIndex") == 0
        focus_tab("Misfire Results", "Fallos de encendido")
        key(Qt.Key_Enter, Qt.KeypadModifier)
        assert bar.property("currentIndex") == 1
        focus_tab("Readiness", "Monitores de emisiones", lambda item: item.property("sectionIndex") == 0)
        key(Qt.Key_Space)
        assert bar.property("currentIndex") == 0
        print("PASS", language, "sidebar, Settings and Readiness: Enter, keypad Enter and Space")
    finally:
        model.shutdown()


if __name__ == "__main__":
    run(os.environ["LANG_TEST"])
