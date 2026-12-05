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
    folders = {"Diagnostics": "diagnostics", "Freeze Frame": "freeze-frame",
               "Readiness": "readiness", "Live Data": "live-data",
               "Graphs": "graphs", "Code Lookup": "code-lookup",
               "Recording Dialog": "recording-dialog", "Navigation": "navigation",
               "Tab Selection": "tab-selection"}
    OUT = EVIDENCE / folders[page]
    OUT.mkdir(parents=True, exist_ok=True)
    FIXTURE = OUT / "fixture.json"


def demo(page):
    configure_case(page)
    from PySide6.QtCore import QUrl, QTimer
    from PySide6.QtGui import QGuiApplication
    from PySide6.QtQml import QQmlApplicationEngine
    from PySide6.QtQuickControls2 import QQuickStyle
    from pyobd_app.app_model import AppModel
    from pyobd_app.i18n import Languages
    from pyobd_app.tab_accessibility import install_sidebar, supported

    QQuickStyle.setStyle("Basic")
    app = QGuiApplication([])
    languages = Languages(app)
    model = AppModel(language=languages.install(app))
    engine = QQmlApplicationEngine()
    engine.rootContext().setContextProperty("appModel", model)
    engine.rootContext().setContextProperty("languages", languages)
    engine.rootContext().setContextProperty("configureAccessibleSidebar", supported())
    engine.load(QUrl.fromLocalFile(str(ROOT / "pyobd_app" / "ui" / "Main.qml")))
    if not engine.rootObjects():
        model.shutdown()
        return 2

    window = engine.rootObjects()[0]
    install_sidebar(window)
    window.show()

    navigation_state = OUT / "navigation.json"
    if page in ("Navigation", "Tab Selection"):
        def write_navigation_state():
            temp = navigation_state.with_suffix(".tmp")
            temp.write_text(json.dumps({"page": model.page}), encoding="utf-8")
            try:
                temp.replace(navigation_state)
            except PermissionError:
                pass
        model.pageChanged.connect(write_navigation_state)
        write_navigation_state()

    timer = QTimer()
    state = {"requested": False, "monitors_written": False}

    def populate_fixture():
        if not model.connected:
            return
        if not state["requested"]:
            if page in ("Navigation", "Tab Selection"):
                (OUT / "demo-ready").touch()
                state["requested"] = True
                timer.stop()
                return
            if page in ("Live Data", "Recording Dialog"):
                # Keep the original startup page until NVDA enters Live Data.
                (OUT / "demo-ready").touch()
            else:
                model.select_page("Diagnostics" if page == "Code Lookup" else page)
                if page == "Graphs":
                    model.add_graph_pid("010C")
                    model.set_graph_view_mode("both")
            if page == "Diagnostics":
                model.refresh_diagnostics()
            elif page == "Freeze Frame":
                model.refresh_freeze_frame()
            elif page == "Readiness":
                model.refresh_readiness()
            state["requested"] = True
            return
        if page == "Diagnostics":
            data = model.diagnosticCodes[:2]
            keys = ("code", "description", "category")
            if len(data) < 2:
                return
        elif page == "Freeze Frame":
            data = model.freezeFrameResults[:5]
            keys = ("pid", "name", "value", "unit")
            if len(data) < 5:
                return
        elif page == "Readiness":
            monitors = model.readinessResults[:2]
            cylinders = model.misfireResults[:2]
            if len(monitors) != 2 or (state["monitors_written"] and len(cylinders) != 2):
                return
        if page == "Code Lookup":
            rows = model.lookup_diagnostic_codes("P030")[:2]
            if len(rows) != 2:
                return
        elif page in ("Live Data", "Recording Dialog"):
            live = model.liveData
            rpm = next((row for row in live if row["pid"] == "010C"), None)
            if not live or not rpm or rpm["value"] in ("", "---") or rpm["unit"] != "rpm":
                return
            rows = {"first": live[0], "rpm": rpm}
        elif page == "Graphs":
            reading = model.reading_for_pid("010C")
            summary = model.graph_summary("010C", 15)
            samples = model.graph_sample_rows("010C", 15)
            if (reading.get("value") in ("", "---") or reading.get("unit") != "rpm"
                    or summary.get("sampleCount", 0) < 2 or len(samples) < 2):
                return
            rows = {
                "pid": "010C",
                "name": reading.get("label", "Engine RPM"),
                "unit": reading.get("unit", ""),
                "summary": summary,
                "samples": samples[-2:],
            }
        elif page == "Readiness":
            rows = {"monitors": monitors, "cylinders": cylinders}
        else:
            rows = [{key: str(row[key]) for key in keys} for row in data]
        temp = FIXTURE.with_suffix(".tmp")
        temp.write_text(json.dumps(rows), encoding="utf-8")
        try:
            temp.replace(FIXTURE)
        except PermissionError:
            return  # Windows can briefly hold the old snapshot open for reading.
        if page == "Readiness":
            state["monitors_written"] = True
        if page != "Readiness" or len(cylinders) == 2:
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


def press(stage, keys, minimum_observation=0.65):
    spy = NvdaLib.getSpyLib()
    spy.wait_for_speech_to_finish()
    start = spy.get_next_speech_index()
    spy.emulateKeyPress(keys, blockUntilProcessed=False)
    time.sleep(minimum_observation)
    spy.wait_for_speech_to_finish()
    speech = str(spy.get_speech_at_index_until_now(start))
    record(stage, keys=keys, speech=speech)
    return speech


def start_demo(page="Diagnostics"):
    global process, app_log
    configure_case(page)
    records.clear()
    FIXTURE.unlink(missing_ok=True)
    ready = OUT / "demo-ready" if page in ("Live Data", "Recording Dialog", "Navigation", "Tab Selection") else FIXTURE
    ready.unlink(missing_ok=True)
    if page in ("Navigation", "Tab Selection"):
        (OUT / "navigation.json").unlink(missing_ok=True)
    app_log = (OUT / "app.log").open("w", encoding="utf-8")
    process = subprocess.Popen([sys.executable, __file__, page], cwd=ROOT, stdout=app_log,
                               stderr=subprocess.STDOUT,
                               env={**os.environ, "PYTHONPATH": str(ROOT)})
    deadline = time.monotonic() + 45
    while time.monotonic() < deadline:
        assert process.poll() is None, "pyOBD demo exited; see app.log"
        if ready.is_file():
            break
        time.sleep(0.25)
    else:
        raise AssertionError("Demo did not initialize the expected fixture; see app.log")
    title = re.compile(r"^pyOBD v", re.IGNORECASE)
    def foreground_is_demo():
        handle = win32gui.GetForegroundWindow()
        _, pid = win32process.GetWindowThreadProcessId(handle)
        return pid == process.pid and bool(title.search(win32gui.GetWindowText(handle)))
    windows = _getLib("WindowsLib")
    switched = False
    deadline = time.monotonic() + 12
    spoken = ""
    while time.monotonic() < deadline:
        if not foreground_is_demo() and not switched:
            windows.taskSwitchToItemMatching(targetWindowNamePattern=title)
            switched = True
        spoken = normalized(press("foreground window", "NVDA+t"))
        if foreground_is_demo() and re.search(r"\bpy\s*obd\s+v\s+\d", spoken):
            return
        if page in ("Live Data", "Recording Dialog", "Navigation", "Tab Selection") and foreground_is_demo() and not switched:
            # Windows sees pyOBD while NVDA still sees the previous window.
            press("refresh the actual foreground activation", "alt+tab")
            if not foreground_is_demo():
                windows.taskSwitchToItemMatching(targetWindowNamePattern=title)
            switched = True
        time.sleep(0.25)
    raise AssertionError(f"NVDA and Windows never agreed on pyOBD as the active window: {spoken}")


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


def phrase_heard(speech, name, state):
    # Match an entire name followed by its state: "Ready" must not
    # accidentally match "Not ready", and cylinder numbers must not drift.
    expected = normalized(f"{name} {state}")
    return f" {expected} " in f" {normalized(speech)} "


def reach_by_tab(stage, matches, key="tab", maximum=28):
    for _ in range(maximum):
        speech = press(stage, key)
        if matches(speech):
            return
        if matches(press(stage + " report focus", "NVDA+tab")):
            return
    raise AssertionError(f"Could not reach {stage} with the keyboard")


def read_readiness_and_misfire():
    rows = json.loads(FIXTURE.read_text(encoding="utf-8"))
    first, second = rows["monitors"]
    match_monitor = lambda utterance, row: phrase_heard(utterance, row["name"], row["status"])
    reach_by_tab("first readiness monitor", lambda utterance: match_monitor(utterance, first))
    spoken = press("next readiness monitor", "rightArrow")
    assert match_monitor(spoken, second), f"Wrong readiness monitor or state: {second}: {spoken}"
    spoken = press("return to first readiness monitor", "leftArrow")
    assert match_monitor(spoken, first), f"Wrong readiness monitor or state: {first}: {spoken}"

    for _ in range(6):
        speech = press("back to result tabs", "shift+tab")
        spoken = normalized(speech + " " + press("report result tab", "NVDA+tab"))
        if re.search(r"\bmisfire results\b.*\btab\b", spoken):
            break
        if re.search(r"\breadiness\b.*\btab\b", spoken):
            moved = normalized(press("move to Misfire Results", "rightArrow")
                               + " " + press("report Misfire Results", "NVDA+tab"))
            assert re.search(r"\bmisfire results\b.*\btab\b", moved), moved
            break
    else:
        raise AssertionError("Could not reach the result tabs from the monitor grid")
    press("activate Misfire Results", "space")
    deadline = time.monotonic() + 15
    while time.monotonic() < deadline:
        rows = json.loads(FIXTURE.read_text(encoding="utf-8"))
        if len(rows["cylinders"]) == 2:
            break
        time.sleep(0.15)
    else:
        raise AssertionError("Keyboard activation did not load the demo cylinder results")
    first, second = rows["cylinders"]
    match_cylinder = lambda utterance, row: phrase_heard(utterance, f"Cylinder {row['cylinder']}", row["result"])
    reach_by_tab("first cylinder result", lambda utterance: match_cylinder(utterance, first), maximum=10)
    spoken = press("next cylinder result", "downArrow")
    assert match_cylinder(spoken, second), f"Wrong cylinder or result: {second}: {spoken}"
    spoken = press("return to first cylinder result", "upArrow")
    assert match_cylinder(spoken, first), f"Wrong cylinder or result: {first}: {spoken}"
    record("verified monitors, states, cylinders and results", **rows)


def pid_in_speech(utterance, pid):
    code = r"\s*".join(map(re.escape, pid.casefold()))
    return bool(re.search(r"\bpid\s+" + code + r"\b", normalized(utterance)))


def _reach_live_reading():
    reach_by_tab("Live Data navigation button", lambda s: bool(
        re.search(r"\blive data\s+button\b", normalized(s))
    ), maximum=30)
    press("open Live Data from the sidebar using the keyboard", "space")
    deadline = time.monotonic() + 40
    while not FIXTURE.is_file() and time.monotonic() < deadline:
        time.sleep(0.2)
    assert FIXTURE.is_file(), "Navigating to Live Data did not produce demo readings"
    rows = json.loads(FIXTURE.read_text(encoding="utf-8"))
    sensor = rows["rpm"]
    assert sensor["pid"] == "010C" and sensor["unit"] == "rpm", sensor

    initial = press("report the initial Live Data focus", "NVDA+tab")
    if "search by sensor name or pid" not in normalized(initial):
        press("open sensor search with the app shortcut", "control+f")
        initial = press("confirm focus on the real sensor search field", "NVDA+tab")
    # Windows occasionally exposes only the top-level Qt window after launch.
    # Refresh its real foreground activation once; all measured input still
    # happens through NVDA on the real search field and sensor controls.
    if "search by sensor name or pid" not in normalized(initial) and "unknown focused" in normalized(initial):
        press("switch out of the window with unavailable accessibility focus", "alt+tab")
        hwnd = win32gui.GetForegroundWindow()
        _, foreground_pid = win32process.GetWindowThreadProcessId(hwnd)
        assert foreground_pid != process.pid, "Could not switch away from pyOBD"
        _getLib("WindowsLib").taskSwitchToItemMatching(
            targetWindowNamePattern=re.compile(r"^pyOBD v", re.IGNORECASE)
        )
        hwnd = win32gui.GetForegroundWindow()
        _, foreground_pid = win32process.GetWindowThreadProcessId(hwnd)
        assert foreground_pid == process.pid, "Focus did not return to the test instance of pyOBD"
        press("focus search after Windows reactivation", "control+f")
        initial = press("confirm real search focus after Windows reactivation", "NVDA+tab")
    assert "search by sensor name or pid" in normalized(initial), initial
    reach_by_tab("first live reading", lambda speech: pid_in_speech(speech, rows["first"]["pid"]))
    return rows


def read_live_sensor_and_controls():
    rows = _reach_live_reading()
    sensor = rows["rpm"]

    def is_sensor(utterance):
        return normalized(sensor["name"]) in normalized(utterance) and pid_in_speech(utterance, sensor["pid"])

    # Walk the real, unfiltered list so the favorite actually changes row order.
    speech = press("read starting sensor", "NVDA+tab")
    for _ in range(24):
        if is_sensor(speech):
            break
        speech = press("next live sensor", "downArrow")
    else:
        raise AssertionError("Could not reach the engine RPM sensor")

    values = set()
    # Demo cycles through every supported PID before showing the next RPM sample.
    deadline = time.monotonic() + 35
    while time.monotonic() < deadline:
        speech = press("report engine RPM and unit without moving focus", "NVDA+tab")
        assert is_sensor(speech), f"Sensor focus changed while telemetry updated: {speech}"
        raw = str(speech).casefold()
        value = re.search(r"\bvalue\s*:?\s*(\d+(?:\s*(?:[.,]|point|dot)\s*\d+)?)\s+revolutions per minute\b", raw)
        assert value, f"Engine RPM value and unit not spoken: {speech}"
        values.add(normalized(value.group(1)))
        if len(values) >= 2:
            break
    assert len(values) >= 2, f"Did not hear two distinct live readings: {values}"

    def require_control(action, checked):
        speech = press(f"report {action} state", "NVDA+tab")
        words = normalized(speech)
        assert is_sensor(speech) and f"{action} {normalized(sensor['name'])}" in words, speech
        assert "check box" in words or "checkbox" in words, speech
        assert "off screen" not in words, f"Focused sensor control is off screen: {speech}"
        off = bool(re.search(r"\b(not checked|unchecked)\b", words))
        on = not off and bool(re.search(r"\bchecked\b", words))
        assert on if checked else off, speech

    press("focus the RPM selection", "rightArrow")
    require_control("select", False)
    press("select Engine RPM", "space")
    require_control("select", True)
    press("focus the RPM favorite", "rightArrow")
    require_control("favorite", False)
    press("favorite Engine RPM and reorder the list", "space")
    require_control("favorite", True)
    press("remove RPM favorite", "space")
    require_control("favorite", False)
    press("return to RPM selection", "leftArrow")
    require_control("select", True)
    press("deselect Engine RPM", "space")
    require_control("select", False)
    press("return to the RPM reading", "leftArrow")
    assert is_sensor(press("reading focus restored", "NVDA+tab"))
    press("leave the live list", "tab")
    assert not is_sensor(press("confirm Tab left the sensor row", "NVDA+tab"))
    record("verified live reading, selection, favorite, stable focus and Tab exit", values=sorted(values))


def verify_code_lookup_dialog():
    rows = json.loads(FIXTURE.read_text(encoding="utf-8"))
    assert [row["code"] for row in rows] == ["P0300", "P0301"], rows
    opener = lambda spoken: bool(re.search(r"\bcode lookup\s+button\b", normalized(spoken)))
    reach_by_tab("Code lookup button", opener, maximum=30)
    opened = press("open Code lookup by keyboard", "space")
    focused = press("report initial focus in the dialog", "NVDA+tab")
    assert "diagnostic trouble code lookup" in normalized(opened + " " + focused), (opened, focused)
    assert "search code or description" in normalized(focused), focused

    for key in ("p", "0", "3", "0"):
        press("type P030 search from the keyboard", key)

    def matches(utterance, row):
        words = normalized(utterance)
        # The speech log spells out the slash used in the P0300 label.
        words = re.sub(r"\brandom slash multiple\b", "random multiple", words)
        code = r"\s*".join(map(re.escape, row["code"].casefold()))
        return bool(re.search(r"\b" + code + r"\b", words)
                    and normalized(row["description"]) in words)

    reach_by_tab("first matching code", lambda speech: matches(speech, rows[0]), maximum=8)
    second = press("next matching code", "downArrow")
    assert matches(second, rows[1]), second
    first = press("return to first matching code", "upArrow")
    assert matches(first, rows[0]), first
    press("close Code lookup with Escape", "escape")
    returned = press("verify focus returned to Code lookup", "NVDA+tab")
    assert opener(returned), returned
    record("verified search, result navigation and restored focus", rows=rows)


def verify_recording_dialog():
    first = _reach_live_reading()["first"]
    press("focus the first sensor selection", "rightArrow")
    selected = press("select one demo sensor", "space")
    focused = press("confirm sensor is selected", "NVDA+tab")
    assert "select" in normalized(focused) and pid_in_speech(focused, first["pid"]), (selected, focused)
    assert re.search(r"\bchecked\b", normalized(focused)) and not re.search(
        r"\b(not checked|unchecked)\b", normalized(focused)
    ), focused

    def button(label):
        return lambda speech: bool(re.search(r"\b" + label + r"\s+button\b", normalized(speech)))

    opener = button("record selected")
    reach_by_tab("Record selected button", opener, key="shift+tab", maximum=15)
    for key in ("escape", "space"):
        opened = press("open the recording dialog", "space")
        name = press("read the recording name field", "NVDA+tab")
        assert "new live data recording" in normalized(opened + " " + name), (opened, name)
        assert "recording name" in normalized(name), name
        if key == "space":
            reach_by_tab("Cancel button in recording dialog", button("cancel"), maximum=5)
        press("cancel the recording without saving", key)
        returned = press("verify focus returned to Record selected", "NVDA+tab")
        assert opener(returned), returned
    record("verified recording title, field, Escape, Cancel and focus restoration")



def verify_graphs_and_data_table():
    row = json.loads(FIXTURE.read_text(encoding="utf-8"))
    assert row["pid"] == "010C" and row["unit"] == "rpm", row
    name = normalized(row["name"])

    def is_rpm_graph(speech):
        words = normalized(speech)
        return name in words and ("chart" in words or "graphic" in words or "graph" in words)

    reach_by_tab("Engine RPM graph", is_rpm_graph, maximum=35)

    def is_summary_row(speech):
        words = normalized(speech)
        return (
            name in words
            and pid_in_speech(speech, row["pid"])
            and "current" in words
            and "minimum" in words
            and "average" in words
            and "maximum" in words
            and "revolutions per minute" in words
        )

    reach_by_tab("Engine RPM data-table row", is_summary_row, maximum=20)

    def samples_button(speech):
        words = normalized(speech)
        return "ver muestras de" in words and name in words and "button" in words

    reach_by_tab("View samples for Engine RPM", samples_button, maximum=6)
    press("open Engine RPM samples", "space")
    first = press("read first Engine RPM sample", "NVDA+tab")
    words = normalized(first)
    assert ("seconds" in words or "segundos" in words) and "revolutions per minute" in words, first
    second = press("move to next Engine RPM sample", "downArrow")
    words = normalized(second)
    assert ("seconds" in words or "segundos" in words) and "revolutions per minute" in words, second
    record("verified graph identity, summary row, spoken unit and sample navigation", fixture=row)



def verify_global_navigation():
    pages = [
        "Overview", "Dashboard", "Live Data", "Graphs", "Diagnostics",
        "Readiness", "Freeze Frame", "Vehicles", "Sessions", "Settings",
    ]
    state_file = OUT / "navigation.json"

    def is_navigation_button(label, speech):
        words = normalized(speech)
        return bool(re.search(
            r"\b" + re.escape(normalized(label)) + r"\s+button\b", words
        ))

    def wait_for_page(label):
        deadline = time.monotonic() + 8
        current = ""
        while time.monotonic() < deadline:
            try:
                current = json.loads(state_file.read_text(encoding="utf-8")).get("page", "")
            except (OSError, json.JSONDecodeError):
                current = ""
            if current == label:
                return
            time.sleep(0.1)
        raise AssertionError(f"Activating {label} did not change the application page: {current}")

    reach_by_tab(
        "Overview navigation button",
        lambda speech: is_navigation_button("Overview", speech),
        maximum=30,
    )
    focused = press("report Overview navigation focus", "NVDA+tab")
    assert is_navigation_button("Overview", focused), focused

    for index, label in enumerate(pages):
        if index:
            spoken = press(f"move to {label} navigation button", "tab")
            if not is_navigation_button(label, spoken):
                spoken += " " + press(f"report {label} navigation focus", "NVDA+tab")
            assert is_navigation_button(label, spoken), spoken

        press(f"activate {label} from the sidebar", "space")
        wait_for_page(label)
        retained = press(f"report focus after opening {label}", "NVDA+tab")
        # NVDA can get a transient UI Automation COM error while Qt swaps
        # pages. Retry only an unanswered query, without moving focus.
        for attempt in range(2):
            if retained.strip():
                break
            time.sleep(0.3)
            retained = press(f"repeat silent focus query for {label} ({attempt + 1})", "NVDA+tab")
        if label == "Live Data":
            # Live Data deliberately focuses its search field on page entry.
            assert re.search(
                r"\bsearch by sensor name or pid\s+edit\b", normalized(retained)
            ), f"Live Data did not focus its search field: {retained!r}"
            # Return to the sidebar by keyboard rather than moving focus
            # programmatically. The next Tab must still reach Graphs.
            reach_by_tab(
                "return to Live Data sidebar button from the search field",
                lambda speech: is_navigation_button("Live Data", speech),
                key="shift+tab",
                maximum=14,
            )
        else:
            assert is_navigation_button(label, retained), (
                f"Could not confirm focus stayed on {label}: {retained!r}"
            )

    for label in reversed(pages[:-1]):
        spoken = press(f"reverse to {label} navigation button", "shift+tab")
        if not is_navigation_button(label, spoken):
            spoken += " " + press(f"report reverse {label} focus", "NVDA+tab")
        assert is_navigation_button(label, spoken), spoken

    record(
        "verified sidebar navigation, page activation, expected focus and return from Live Data",
        pages=pages,
    )


def verify_tab_selection():
    def is_tab(label, speech):
        return bool(re.search(r"\b" + label.casefold() + r"(?:\s+selected)?\s+tab\b", normalized(speech)))

    def says_selected(speech):
        return bool(re.search(r"\bselected\b", normalized(speech))) and not bool(
            re.search(r"\bnot\s+selected\b", normalized(speech))
        )

    def snapshot(stage, expected_page):
        hwnd = win32gui.GetForegroundWindow()
        assert win32process.GetWindowThreadProcessId(hwnd)[1] == process.pid
        result = subprocess.run(
            ["powershell.exe", "-NoProfile", "-NonInteractive", "-File",
             str(ROOT / "ci" / "nvda" / "tab-selection.ps1"), str(hwnd)],
            capture_output=True, text=True, timeout=20, check=False,
        )
        assert result.returncode == 0, result.stderr
        state = json.loads(result.stdout)
        page = json.loads((OUT / "navigation.json").read_text(encoding="utf-8"))["page"]
        record(stage, page=page, windows=state)
        assert page == expected_page, f"{stage}: opened {page!r}, expected {expected_page!r}"
        return state

    reach_by_tab("Overview tab", lambda speech: is_tab("Overview", speech), maximum=30)
    initial = press("read Overview", "NVDA+tab")
    before = snapshot("Overview has focus", "Overview")
    moved_speech = press("Tab to Dashboard without opening it", "tab")
    moved = snapshot("Dashboard has focus; Overview is still open", "Overview")
    after_speech = press("open Dashboard with Enter", "enter", minimum_observation=4.0)
    after = snapshot("Dashboard is now open", "Dashboard")
    reported = press("read Dashboard after Enter", "NVDA+tab", minimum_observation=4.0)

    assert before == {"Overview": {"focused": True, "selected": True},
                      "Dashboard": {"focused": False, "selected": False}}, before
    assert is_tab("Overview", initial) and says_selected(initial), initial
    assert moved == {"Overview": {"focused": False, "selected": True},
                     "Dashboard": {"focused": True, "selected": False}}, moved
    assert is_tab("Dashboard", moved_speech) and not says_selected(moved_speech), moved_speech
    assert after == {"Overview": {"focused": False, "selected": False},
                     "Dashboard": {"focused": True, "selected": True}}, after
    assert says_selected(after_speech), f"Enter did not announce selection: {after_speech!r}"
    assert is_tab("Dashboard", reported) and says_selected(reported), (
        f"NVDA focus report after Enter: {reported!r}"
    )

    # Capture the automatic speech before requesting a different focus report.
    live_speech = press("Tab to Live Data without opening it", "tab", minimum_observation=3.0)
    away = snapshot("Focus left Dashboard; Dashboard stays selected", "Dashboard")
    return_speech = press("Shift+Tab back to the open Dashboard", "shift+tab", minimum_observation=4.0)
    returned = snapshot("Focus returned to the still-selected Dashboard", "Dashboard")
    return_report = press("Explicit focus report after returning", "NVDA+tab")
    assert away["Dashboard"] == {"focused": False, "selected": True}, away
    assert is_tab("Live Data", live_speech) and not says_selected(live_speech), live_speech
    assert returned == after, returned
    diagnostics = ""
    if not (is_tab("Dashboard", return_speech) and says_selected(return_speech)):
        result = subprocess.run(
            ["powershell.exe", "-NoProfile", "-NonInteractive", "-File",
             str(ROOT / "ci" / "nvda" / "tab-selection.ps1"), str(win32gui.GetForegroundWindow()),
             "-DiagnoseContainer"],
            capture_output=True, text=True, timeout=25, check=False,
        )
        diagnostics = result.stdout + result.stderr
    assert is_tab("Dashboard", return_speech) and says_selected(return_speech), (
        f"Focus and selection returned correctly; automatic speech: {return_speech!r}; "
        f"explicit focus report: {return_report!r}\n{diagnostics}"
    )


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
