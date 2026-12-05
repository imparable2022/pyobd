"""Translate known catalog entries for display; leave unknown source text intact."""
from functools import lru_cache
from itertools import product
import json
from pathlib import Path
import unicodedata


@lru_cache(maxsize=2)
def catalog(language):
    if language != "es":
        return {}
    path = Path(__file__).with_name("resources") / "technical_es.json"
    return json.loads(path.read_text(encoding="utf-8"))


def label(language, group, source):
    if group == "freeze":
        # Mode 02 reuses the Mode 01 descriptions with a "DTC " prefix.
        return catalog(language).get("pid", {}).get(source[4:] if source.startswith("DTC ") else source, source)
    return catalog(language).get(group, {}).get(source, source)


def diagnostic_description(language, code, source):
    entry = catalog(language).get("dtc", {}).get(code.upper())
    if entry and source == entry["source"]:
        return entry["translation"]
    return source


def searchable(text):
    return "".join(
        c for c in unicodedata.normalize("NFKD", text.casefold())
        if not unicodedata.combining(c)
    )


@lru_cache(maxsize=2)
def _fuel_status_pairs(language):
    if language != "es":
        return {}
    from obd.codes import FUEL_STATUS
    values = ["", *FUEL_STATUS]
    table = catalog(language)["value"]
    return {
        str(pair): " / ".join(table.get(value, value) for value in pair if value)
        for pair in product(values, repeat=2) if any(pair)
    }


def telemetry_value(language, pid, value):
    if language != "es" or not isinstance(value, str):
        return value
    if pid in {"0103", "0203"}:
        return _fuel_status_pairs(language).get(value, value)
    if pid in {"0112", "0212", "011C", "021C", "0151", "0251"}:
        return label(language, "value", value)
    return value


def widget_title(language, widget_id, source):
    builtins = {
        "rpm": "Engine RPM", "dash-rpm": "Engine RPM",
        "speed": "Vehicle Speed", "dash-speed": "Vehicle Speed",
        "health": "Vehicle Health", "readiness": "Readiness",
    }
    return label(language, "widget", source) if builtins.get(widget_id) == source else source
