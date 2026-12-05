# pyOBD 3

[Read in English](README.md)

> Modificado por FareBrothers, LLC. Cambios realizados a partir del 5 de abril de 2026.

pyOBD es una aplicación multiplataforma de diagnóstico OBD-II, hecha con Qt y QML. Se basa en [pyOBD de barracuda-fsh](https://github.com/barracuda-fsh/pyobd) y en el proyecto original de Donour Sizemore.

## Qué puede hacer

- Mostrar datos OBD-II en vivo y buscar los parámetros (PID) por nombre o código.
- Personalizar tableros con indicadores digitales y de aguja.
- Mostrar varios gráficos en vivo, grabar sesiones y reproducirlas.
- Leer códigos de falla almacenados, pendientes y permanentes.
- Consultar mediciones guardadas, monitores de emisiones y resultados del modo 06.
- Guardar perfiles de vehículos y asignarles un tablero predeterminado.
- Conectar por puerto serie, Wi-Fi, Bluetooth SPP o URL personalizada, o probar sin adaptador en modo demostración.
- Usar un tema claro u oscuro.

## Descargar

Las [versiones del proyecto original](https://github.com/alexfare/pyobd/releases/latest) incluyen instaladores para Windows, macOS con Apple Silicon y Ubuntu/Debian, con las bibliotecas necesarias. No son los instaladores de esta rama de traducción. Para probar el español de este fork, usa el código de `localization/es`.

## Ejecutar desde el código fuente

Se requiere Python 3.8 o posterior y una versión de PySide6 compatible con ese entorno.

```bash
python -m pip install -r requirements.txt
python pyobd.py
```

En **Settings → General → Application language** puedes elegir **Español**, **English** o **Idioma del sistema**. Reinicia pyOBD para aplicar el cambio. Si el idioma del sistema no tiene traducción, el programa muestra los textos originales en inglés.

## Conectar un adaptador

Conecta un adaptador compatible con ELM327, pon el vehículo en contacto y elige un método en **Ajustes → Conexión**:

| Tipo | Qué indicar |
| --- | --- |
| Demostración | No se necesita adaptador. El vehículo se simula. |
| Detectar automáticamente | Busca los adaptadores serie disponibles. |
| USB / Serie | Puerto serie y velocidad de transmisión. |
| Wi-Fi | Dirección y puerto del adaptador, por ejemplo, `192.168.0.10:35000`. |
| Bluetooth | Adaptador SPP/RFCOMM ya emparejado. |
| URL personalizada | Dirección compatible con pyserial, por ejemplo, `socket://192.168.0.10:35000`. |

Las lecturas disponibles dependen del vehículo. pyOBD se centra en los datos estándar OBD-II del motor. No ofrece diagnóstico específico del fabricante para el ABS, los airbags ni los módulos de carrocería.

## Catálogo de fallas

El glosario incluido cubre los **2.066 códigos** del catálogo de escritorio. Puedes buscar por código o por descripción en español o inglés, con o sin tildes. Los códigos, los valores numéricos y las unidades no cambian al elegir otro idioma. Las respuestas directas del adaptador y los textos específicos del fabricante que no coinciden con una entrada conocida conservan su redacción original.

## Soporte y seguridad

- [Soporte del proyecto original](https://farebros.com/module.php?module=app_directory&page=support&slug=pyobd)
- [Política de seguridad](SECURITY.md)

## Licencia

pyOBD se distribuye bajo la licencia GPL-2.0. Consulta [COPYING](COPYING). Las licencias de los componentes de terceros están en [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Visita [FareBrothers](https://farebros.com) para conocer sus otros proyectos.

## Colaborar con la traducción

Los textos de la interfaz están en `pyobd_app/resources/pyobd_es.ts`. Para actualizar y compilar el catálogo con Qt para Python:

```sh
pyside6-lupdate pyobd_app/ui pyobd_app/app_model.py -ts pyobd_app/resources/pyobd_es.ts
pyside6-lrelease -nounfinished pyobd_app/resources/pyobd_es.ts -qm pyobd_app/resources/pyobd_es.qm
```

Incluye los dos archivos al guardar cambios. Los nombres de los sensores y las descripciones de los códigos están en `pyobd_app/resources/technical_es.json`. Mantén separados los textos que se muestran y los identificadores internos.
