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
EVIDENCE = Path(os.environ["PYOBD_EVIDENCE"])
OUT = EVIDENCE
OUT.mkdir(parents=True, exist_ok=True)
FIXTURE = OUT / "fixture.json"


def configure_case(page):
    global OUT, FIXTURE
    if page not in ("Diagnostics", "Freeze Frame"):
        raise ValueError(page)
    OUT = EVIDENCE / ("freeze-frame" if page == "Freeze Frame" else "diagnostics")
    OUT.mkdir(parents=True, exist_ok=True)
    FIXTURE = OUT / "fixture.json"


def demo(page):
    configure_case(page)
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
            model.select_page(page)
            if page == "Diagnostics":
                model.refresh_diagnostics()
            else:
                model.refresh_freeze_frame()
            state["requested"] = True
            return
        if page == "Diagnostics":
            data = model.diagnosticCodes[:2]
            keys = ("code", "description", "category")
            if len(data) < 2:
                return
        else:
            data = model.freezeFrameResults[:5]
            keys = ("pid", "name", "value", "unit")
            if len(data) < 5:
                return
        rows = [{key: str(row[key]) for key in keys} for row in data]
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
    sys.exit(demo(sys.argv[1]))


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


def start_demo(page="Diagnostics"):
    global process, app_log
    configure_case(page)
    records.clear()
    FIXTURE.unlink(missing_ok=True)
    app_log = (OUT / "app.log").open("w", encoding="utf-8")
    process = subprocess.Popen([sys.executable, __file__, page], cwd=ROOT, stdout=app_log,
                               stderr=subprocess.STDOUT,
                               env={**os.environ, "PYTHONPATH": str(ROOT)})
    deadline = time.monotonic() + 45
    while time.monotonic() < deadline:
        assert process.poll() is None, "pyOBD demo exited; see app.log"
        if FIXTURE.is_file():
            break
        time.sleep(0.25)
    else:
        raise AssertionError("Demo did not produce the expected rows; see app.log")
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


def captures_freeze_row(text, row):
    spoken = normalized(text)
    pid = r"\s*".join(map(re.escape, row["pid"].casefold()))
    value = normalized(row["value"])
    # NVDA may insert “point” or “dot” into the spoken decimal.
    spoken_value = re.sub(r"(?<=\d) (?:point|dot) (?=\d)", " ", spoken)
    unit = {"%": "percent", "C": "degrees Celsius", "u": "u"}[row["unit"]]
    return bool(re.search(r"\b" + pid + r"\b", spoken)
                and normalized(row["name"]) in spoken
                and re.search(r"\b" + re.escape(value + " " + normalized(unit)) + r"\b", spoken_value))


def read_freeze_frame_rows():
    rows = json.loads(FIXTURE.read_text(encoding="utf-8"))
    assert len(rows) == 5 and [r["pid"] for r in rows[-2:]] == ["0204", "0205"], rows
    assert [r["unit"] for r in rows[-2:]] == ["%", "C"], rows
    first_pid = r"\s*".join(map(re.escape, rows[0]["pid"].casefold()))
    for _ in range(28):
        spoken = press("tab toward freeze frame list", "tab")
        spoken += " " + press("report focused freeze frame item", "NVDA+tab")
        if re.search(r"\b" + first_pid + r"\b", normalized(spoken)):
            # NVDA separates the plural initialism "DTCs" into "DT Cs".
            heard = re.sub(r"\bdt cs\b", "dtcs", normalized(spoken))
            assert normalized(rows[0]["name"]) in heard, spoken
            break
    else:
        raise AssertionError("NVDA did not reach the first Freeze Frame row")
    for i in range(1, len(rows)):
        spoken = press(f"move to freeze frame row {i + 1}", "downArrow")
        if i >= 3:
            assert captures_freeze_row(spoken, rows[i]), f"Missing freeze frame data or units: {rows[i]}: {spoken}"
    previous = press("return to engine load", "upArrow")
    assert captures_freeze_row(previous, rows[-2]), previous
    record("verified temperature and engine load", rows=rows[-2:])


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
