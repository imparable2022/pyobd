"""Run from the project root with QT_QPA_PLATFORM=offscreen and LANG_TEST=en or es.

Use an isolated HOME and XDG_CONFIG_HOME: the fixture sets the UI language.
No vehicle or adapter is connected.
"""
from pathlib import Path
import os
from PySide6.QtCore import Qt, QSettings, QUrl
from PySide6.QtGui import QAccessible, QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuickControls2 import QQuickStyle
from PySide6.QtTest import QTest
from pyobd_app.app_model import AppModel
from pyobd_app.i18n import Languages
QQuickStyle.setStyle("Basic")
app=QGuiApplication([])
lang=os.environ["LANG_TEST"]
s=QSettings("Fare Brothers, LLC","pyOBD")
s.setValue("ui/language",lang)
s.sync()
languages=Languages(app)
assert languages.install(app)==lang
model=AppModel(language=lang)
engine=QQmlApplicationEngine()
ctx=engine.rootContext()
ctx.setContextProperty("appModel",model)
ctx.setContextProperty("languages",languages)
engine.load(QUrl.fromLocalFile(str(Path("pyobd_app/ui/Main.qml").resolve())))
assert engine.rootObjects()
win=engine.rootObjects()[0]
win.requestActivate()
QTest.qWait(50)
def key(k,mod=Qt.NoModifier):
 QTest.keyClick(win,k,mod);QTest.qWait(25)
def find_empty(name):
 for _ in range(100):
  f=win.activeFocusItem()
  ax=QAccessible.queryAccessibleInterface(f) if f else None
  if ax and ax.role()==QAccessible.Role.List and ax.text(QAccessible.Text.Name)==name:
   assert f.property("count")==0
   assert f.property("currentIndex")==-1
   key(Qt.Key_Down)
   assert f.property("currentIndex")==-1
   key(Qt.Key_Tab)
   assert win.activeFocusItem()!=f
   key(Qt.Key_Backtab,Qt.ShiftModifier)
   assert win.activeFocusItem()==f,(name,win.activeFocusItem())
   return
  key(Qt.Key_Tab)
 raise AssertionError((name, win.activeFocusItem()))
cases=[("Diagnostics","Diagnostic codes, no results","Códigos de falla, sin resultados"),("Live Data","Live sensor readings, no results","Datos en vivo de los sensores, sin resultados"),("Freeze Frame","Freeze frame values, no results","Mediciones guardadas, sin resultados"),("Readiness","Readiness monitors, no results","Monitores de emisiones, sin resultados"),("Sessions","Recorded sessions, empty","Sesiones grabadas, sin contenido")]
for page,en,es in cases:
 model.select_page(page)
 QTest.qWait(100)
 find_empty(es if lang=="es" else en)
 print("PASS",lang,page,flush=True)
model.shutdown()
del engine
