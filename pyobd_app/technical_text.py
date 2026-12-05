"""Translate known catalog entries for display; leave unknown source text intact."""
from functools import lru_cache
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
