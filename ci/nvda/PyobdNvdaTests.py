"""Run the desktop demo fixture, or test it with NV Access's real speech spy."""
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import time
import unicodedata

ROOT = Path(os.environ["PYOBD_ROOT"])
OUT = Path(os.environ["PYOBD_EVIDENCE"])
OUT.mkdir(parents=True, exist_ok=True)
FIXTURE = OUT / "fixture.json"


def demo():
    from PySide6.QtCore import QUrl, QTimer
    from PySide6.QtGui import QGuiApplication
    from PySide6.QtQml import QQmlApplicationEngine
    from PySide6.QtQuickControls2 import QQuickStyle
    from pyobd_app.app_model import AppModel

    QQuickStyle.setStyle("Basic")
    app = QGuiApplication([])
    model = AppModel()
    engine = QQmlApplicationEngine()
    engine.rootContext().setContextProperty("appModel", model)
    engine.load(QUrl.fromLocalFile(str(ROOT / "pyobd_app" / "ui" / "Main.qml")))
    if not engine.rootObjects():
        model.shutdown()
        return 2

    timer = QTimer()
    state = {"requested": False}

    def populate_fixture():
        if not model.connected:
            return
        if not state["requested"]:
            model.select_page("Diagnostics")
            model.refresh_diagnostics()
            state["requested"] = True
            return
        if len(model.diagnosticCodes) < 2:
            return
        rows = [{key: str(row[key]) for key in ("code", "description", "category")}
                for row in model.diagnosticCodes[:2]]
        temp = FIXTURE.with_suffix(".tmp")
        temp.write_text(json.dumps(rows), encoding="utf-8")
        temp.replace(FIXTURE)
        timer.stop()

    # Preparation only. The actual traversal is driven exclusively by NVDA.
    model.connect_vehicle("Demo", "", "", "AUTO", "1", "5", "NORMAL", "METRIC")
    timer.timeout.connect(populate_fixture)
    timer.start(100)
    try:
        return app.exec()
    finally:
        model.shutdown()


if __name__ == "__main__":
    sys.exit(demo())


import NvdaLib
from SystemTestSpy import _getLib
import win32gui
import win32process

records = []
process = None
app_log = None


def normalized(text):
    return " ".join(re.findall(r"\w+", unicodedata.normalize("NFKC", str(text)).casefold()))


def captures_row(text, row):
    spoken = normalized(text)
    # NVDA may pronounce trouble codes as a word or spell their characters.
    code = r"\s*".join(map(re.escape, row["code"].casefold()))
    return bool(re.search(r"\b" + code + r"\b", spoken)
                and normalized(row["description"]) in spoken
                and normalized(row["category"]) in spoken.split())


def record(stage, **details):
    records.append(dict(stage=stage, **details))
    (OUT / "speech.json").write_text(json.dumps(records, indent=2), encoding="utf-8")


def press(stage, keys):
    spy = NvdaLib.getSpyLib()
    spy.wait_for_speech_to_finish()
    start = spy.get_next_speech_index()
    spy.emulateKeyPress(keys, blockUntilProcessed=False)
    time.sleep(0.65)
    spy.wait_for_speech_to_finish()
    speech = str(spy.get_speech_at_index_until_now(start))
    record(stage, keys=keys, speech=speech)
    return speech


def start_demo():
    global process, app_log
    FIXTURE.unlink(missing_ok=True)
    app_log = (OUT / "app.log").open("w", encoding="utf-8")
    process = subprocess.Popen([sys.executable, __file__], cwd=ROOT, stdout=app_log,
                               stderr=subprocess.STDOUT,
                               env={**os.environ, "PYTHONPATH": str(ROOT)})
    deadline = time.monotonic() + 45
    while time.monotonic() < deadline:
        assert process.poll() is None, "pyOBD demo exited; see app.log"
        if FIXTURE.is_file():
            break
        time.sleep(0.25)
    else:
        raise AssertionError("Demo did not produce two diagnostic rows; see app.log")
    title = re.compile(r"^pyOBD v", re.IGNORECASE)
    def foreground_is_demo():
        handle = win32gui.GetForegroundWindow()
        _, pid = win32process.GetWindowThreadProcessId(handle)
        return pid == process.pid and bool(title.search(win32gui.GetWindowText(handle)))
    if not foreground_is_demo():
        _getLib("WindowsLib").taskSwitchToItemMatching(targetWindowNamePattern=title)
    assert foreground_is_demo(), "pyOBD demo did not receive foreground focus"
    spoken = normalized(press("foreground window", "NVDA+t"))
    # NVDA separates the app's mixed-case name when announcing the title.
    assert re.search(r"\bpy\s*obd\s+v\s+\d", spoken), f"NVDA did not report pyOBD: {spoken}"


def read_two_diagnostic_rows():
    rows = json.loads(FIXTURE.read_text(encoding="utf-8"))
    assert len(rows) == 2 and rows[0]["code"] != rows[1]["code"], rows
    for _ in range(28):
        spoken = press("tab toward diagnostic list", "tab")
        if captures_row(spoken, rows[0]):
            break
        spoken = press("report focused item", "NVDA+tab")
        if captures_row(spoken, rows[0]):
            break
    else:
        raise AssertionError(f"NVDA did not announce the first complete row: {rows[0]}")
    second = press("move to the next diagnostic row", "downArrow")
    assert captures_row(second, rows[1]), f"NVDA did not announce the second complete row: {second}"
    first = press("return to the first diagnostic row", "upArrow")
    assert captures_row(first, rows[0]), f"NVDA did not announce the first complete row again: {first}"
    record("verified both rows", rows=rows)


def stop_demo():
    if process is not None and process.poll() is None:
        process.terminate()
        try:
            process.wait(timeout=8)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait(timeout=8)
    if app_log is not None:
        app_log.close()
