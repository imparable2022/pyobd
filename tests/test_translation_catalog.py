import unittest
from pathlib import Path
import re
import xml.etree.ElementTree as ET


class TranslationCatalogTest(unittest.TestCase):
    def test_spanish_catalog_is_complete_for_marked_messages(self):
        root = Path(__file__).resolve().parents[1] / "pyobd_app"
        catalog = ET.parse(root / "resources" / "pyobd_es.ts")
        self.assertEqual(catalog.getroot().attrib["language"], "es")
        for message in catalog.findall(".//message"):
            source = message.findtext("source")
            translation = message.find("translation")
            with self.subTest(source=source):
                variants = [item.text for item in translation.findall('numerusform')] or [translation.text]
                for variant in variants:
                    self.assertTrue(variant)
                    self.assertCountEqual(re.findall(r'%[1-9n]', source), re.findall(r'%[1-9n]', variant))
                self.assertNotIn(translation.get("type"), {"unfinished", "obsolete", "vanished"})


    def test_compiled_translation_is_packaged(self):
        root = Path(__file__).resolve().parents[1] / "pyobd_app"
        qm = root / "resources" / "pyobd_es.qm"
        self.assertTrue(qm.read_bytes().startswith(bytes.fromhex("3cb86418caef9c95cd211cbf60a1bddd")))
