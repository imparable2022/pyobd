import unittest

from obd2_codes import pcodes
from pyobd_app.technical_text import catalog, diagnostic_description, label, searchable


class TechnicalTextTest(unittest.TestCase):
    def test_spanish_catalog_covers_every_original_code(self):
        translations = catalog("es")["dtc"]
        self.assertEqual(set(pcodes), set(translations))
        for code, entry in translations.items():
            with self.subTest(code=code):
                self.assertEqual(entry["source"], pcodes[code])
                self.assertTrue(entry["translation"].strip())

    def test_unknown_or_vendor_specific_text_is_not_rewritten(self):
        self.assertEqual(diagnostic_description("es", "P0300", "Manufacturer-specific"), "Manufacturer-specific")
        self.assertEqual(diagnostic_description("es", "P0000", "Unknown code"), "Unknown code")
        self.assertEqual(diagnostic_description("en", "P0300", pcodes["P0300"]), pcodes["P0300"])

    def test_known_terms_and_search_accent(self):
        self.assertIn("fallos de encendido", diagnostic_description("es", "P0300", pcodes["P0300"]))
        self.assertEqual(label("es", "pid", "Engine RPM"), "Revoluciones del motor (RPM)")
        self.assertEqual(label("en", "pid", "Engine RPM"), "Engine RPM")
        self.assertEqual(searchable("Cilíndro"), "cilindro")

    def test_standard_sensor_catalog_has_spanish_names(self):
        from obd import commands
        for mode in (1, 2):
            for command in commands[mode]:
                if command:
                    with self.subTest(pid=command.command):
                        group = "pid" if mode == 1 else "freeze"
                        self.assertNotEqual(label("es", group, command.desc), command.desc)
                        self.assertEqual(label("en", group, command.desc), command.desc)

    def test_telemetry_values_preserve_measurements_and_raw_strings(self):
        from obd.codes import AIR_STATUS, FUEL_STATUS, FUEL_TYPES, OBD_COMPLIANCE
        from pyobd_app.technical_text import telemetry_value
        self.assertTrue(set(AIR_STATUS + FUEL_STATUS + FUEL_TYPES + OBD_COMPLIANCE) <= set(catalog("es")["value"]))
        self.assertEqual(telemetry_value("es", "0151", "Gasoline"), "Gasolina")
        self.assertEqual(telemetry_value("en", "0151", "Gasoline"), "Gasoline")
        self.assertEqual(telemetry_value("es", "0251", "Gasoline"), "Gasolina")
        self.assertEqual(telemetry_value("es", "0151", "ACME private value"), "ACME private value")
        self.assertEqual(telemetry_value("es", "010C", "1200"), "1200")
        self.assertEqual(
            telemetry_value("es", "0103", str((FUEL_STATUS[0], ""))),
            "Lazo abierto por temperatura insuficiente del motor",
        )
        self.assertEqual(
            label("es", "error", "Vehicle connection lost"),
            "Se perdió la conexión con el vehículo",
        )
        self.assertEqual(label("es", "error", "NO DATA"), "NO DATA")

    def test_only_default_widget_titles_are_translated(self):
        from pyobd_app.technical_text import widget_title
        self.assertEqual(widget_title("es", "dash-rpm", "Engine RPM"), "Revoluciones del motor (RPM)")
        self.assertEqual(widget_title("es", "dash-rpm", "My widget"), "My widget")
        self.assertEqual(widget_title("es", "custom", "Engine RPM"), "Engine RPM")
