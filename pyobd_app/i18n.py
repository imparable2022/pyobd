"""Qt translation setup for the desktop application."""

from pathlib import Path

from PySide6.QtCore import QLibraryInfo, QLocale, QObject, Property, QSettings, QTranslator, Slot


class Languages(QObject):
    def __init__(self, parent=None):
        super().__init__(parent)
        self._settings = QSettings("Fare Brothers, LLC", "pyOBD")
        self._choice = self._settings.value("ui/language", "", type=str)
        if self._choice not in ("", "en", "es"):
            self._choice = ""

    @Property(str, constant=True)
    def choice(self):
        return self._choice

    @Slot(str)
    def save(self, choice):
        if choice in ("", "en", "es"):
            self._settings.setValue("ui/language", choice)
            self._settings.sync()

    def install(self, app):
        if (self._choice or QLocale.system().name()).split("_", 1)[0] != "es":
            return "en"
        catalog = QTranslator(app)
        path = Path(__file__).parent / "resources" / "pyobd_es.qm"
        if not catalog.load(str(path)):
            return "en"
        qt_catalog = QTranslator(app)
        folder = QLibraryInfo.path(QLibraryInfo.LibraryPath.TranslationsPath)
        if qt_catalog.load("qtbase_es", folder):
            app.installTranslator(qt_catalog)
        app.installTranslator(catalog)
        self._catalogs = (qt_catalog, catalog)
        return "es"
