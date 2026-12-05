# pyOBD 3

[Documentación en español](README.es.md)

> Modified by FareBrothers, LLC. Modifications made from 2026-04-05 onward.

pyOBD is a modern, cross-platform OBD-II diagnostic application built with Qt/QML. It is based on [pyOBD by barracuda-fsh](https://github.com/barracuda-fsh/pyobd) and the original project by Donour Sizemore.

## Features

- Live OBD-II data with searchable PID selection
- Custom dashboards with digital and dial gauges
- Multiple live graphs and session recording/replay
- Stored, pending, and permanent diagnostic trouble codes
- Freeze-frame data, readiness monitors, and Mode 06 test results
- Vehicle profiles with default dashboards
- Serial, Wi-Fi, Bluetooth SPP, custom URL, and demo connections
- Light and dark themes

## Download

Download the latest Windows, Apple Silicon macOS, or Ubuntu/Debian installer from [Releases](https://github.com/alexfare/pyobd/releases/latest). Packaged releases include the required runtime and libraries.

## Source

Python 3.8 or newer is required.

```bash
python -m pip install -r requirements.txt
python pyobd.py
```

## Connecting

Connect an ELM327-compatible adapter, turn the ignition on, open **Settings**, and select a connection method:

| Type | Target |
| --- | --- |
| Demo | Simulated vehicle; no hardware required |
| Auto detect | Searches available serial adapters |
| USB / Serial | Serial port and baud rate |
| Wi-Fi | Adapter host and port, such as `192.168.0.10:35000` |
| Bluetooth | Paired SPP/RFCOMM adapter |
| Custom URL | pyserial URL, such as `socket://192.168.0.10:35000` |

Available readings vary by vehicle. pyOBD focuses on standard engine OBD-II data and does not provide manufacturer-specific ABS, airbag, or body-module diagnostics.

## Support and security

- [Support](https://farebros.com/module.php?module=app_directory&page=support&slug=pyobd)
- [Security policy](SECURITY.md)

## License

pyOBD is licensed under GPL-2.0. See [COPYING](COPYING). Third-party components and licenses are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Visit [FareBrothers](https://farebros.com) for other FareBrothers projects.

### Application language

Open **Settings → General → Application language**, choose **System language**,
**English**, or **Español**, and restart pyOBD. If no supported translation is
available for the system language, pyOBD keeps the original English text.

For translation contributors, edit the Spanish catalog
`pyobd_app/resources/pyobd_es.ts`. Refresh and compile it with Qt for Python:

```sh
pyside6-lupdate pyobd_app/ui pyobd_app/app_model.py -ts pyobd_app/resources/pyobd_es.ts
pyside6-lrelease -nounfinished pyobd_app/resources/pyobd_es.ts -qm pyobd_app/resources/pyobd_es.qm
```

Commit both files. Keep internal page identifiers, diagnostic codes, protocol
names, and user-entered text separate from display labels.

The Spanish interface includes a separate technical glossary in
`pyobd_app/resources/technical_es.json`. Diagnostic translations apply only if
the trouble code and its English source match. The Spanish glossary covers every code shipped in the built-in desktop catalog.
Codes and measurements stay unchanged. Unknown codes, manufacturer-specific
messages that do not match the built-in text, and raw adapter responses keep
their original wording. Search accepts the
code, the original description, or the Spanish wording where available; it
does not require accents.
