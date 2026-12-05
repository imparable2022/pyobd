import unittest

from obd2_codes import pcodes
from pyobd_app.technical_text import catalog, diagnostic_description, label, searchable


class TechnicalTextTest(unittest.TestCase):
    def test_source_matches_current_catalog(self):
        for code, entry in catalog("es")["dtc"].items():
            with self.subTest(code=code):
                self.assertEqual(entry["source"], pcodes[code])
                self.assertTrue(entry["translation"])

    def test_unknown_or_vendor_specific_text_is_not_rewritten(self):
        self.assertEqual(diagnostic_description("es", "P0300", "Manufacturer-specific"), "Manufacturer-specific")
        self.assertEqual(diagnostic_description("es", "P0000", "Unknown code"), "Unknown code")
        self.assertEqual(diagnostic_description("en", "P0300", pcodes["P0300"]), pcodes["P0300"])

    def test_known_terms_and_search_accent(self):
        self.assertIn("fallos de encendido", diagnostic_description("es", "P0300", pcodes["P0300"]))
        self.assertEqual(label("es", "pid", "Engine RPM"), "Revoluciones del motor (RPM)")
        self.assertEqual(label("en", "pid", "Engine RPM"), "Engine RPM")
        self.assertEqual(searchable("Cilíndro"), "cilindro")
