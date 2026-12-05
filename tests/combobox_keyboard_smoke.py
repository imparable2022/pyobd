"""Exercise the shared combo box with Qt keyboard events and no adapter.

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
    engine.load(QUrl.fromLocalFile(str(Path("pyobd_app/ui/Main.qml").resolve())))
    assert engine.rootObjects()
    win = engine.rootObjects()[0]
    win.requestActivate()

    def key(value, modifier=Qt.NoModifier):
        QTest.keyClick(win, value, modifier)
        QTest.qWait(25)

    def focus_combo(object_name, label, current):
        for _ in range(90):
            item = win.activeFocusItem()
            if item and item.objectName() == object_name:
                ax = QAccessible.queryAccessibleInterface(item)
                assert ax and ax.role() == QAccessible.Role.ComboBox
                assert ax.text(QAccessible.Text.Name) == f"{label}, {current}"
                return item
            key(Qt.Key_Tab)
        raise AssertionError(object_name)

    def popup_is_visible(item):
        return item.property("optionsOpen")

    try:
        model.select_page("Graphs")
        QTest.qWait(100)
        item = focus_combo("graphTimeRangeChoice",
                           "Intervalo de tiempo" if language == "es" else "Time range",
                           "Automático" if language == "es" else "Auto")
        key(Qt.Key_Down)
        assert item.property("currentValue") == 15
        assert QAccessible.queryAccessibleInterface(item).text(QAccessible.Text.Name).endswith("15 s")
        key(Qt.Key_Down, Qt.AltModifier)
        assert popup_is_visible(item), "Alt+Down must open the options"
        key(Qt.Key_Up, Qt.AltModifier)
        QTest.qWait(400)
        assert not popup_is_visible(item), "Alt+Up must close the options"
        assert item.hasActiveFocus()
        assert item.property("currentValue") == 15
        key(Qt.Key_Down)
        assert item.property("currentValue") == 30
        view = focus_combo("graphViewChoice","Vista" if language == "es" else "View",
                           "Gráficos" if language == "es" else "Graphs")
        key(Qt.Key_Down)
        assert view.property("currentValue") == "table"
        assert model.graphViewMode == "table"
        key(Qt.Key_Down, Qt.AltModifier)
        assert popup_is_visible(view)
        key(Qt.Key_Escape)
        QTest.qWait(400)
        assert not popup_is_visible(view)
        assert view.hasActiveFocus()
        print("PASS", language, "time range and view: values, selection, Alt+Down, Alt+Up and Escape")
    finally:
        model.shutdown()


if __name__ == "__main__":
    run(os.environ["LANG_TEST"])
