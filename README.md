# Chosky Worklog

**Cuánto trabajas y en qué, apuntado solo y guardado solo en tu Mac.**

![Resumen del día con su línea temporal y los últimos siete días](docs/capturas/hoy.webp)

| Estado | Dónde funciona | Hecho con |
| --- | --- | --- |
| 👉🏼👈🏻 A medias | macOS 14 o posterior (compilado en Apple Silicon) | Swift, SwiftUI, Swift Charts, SQLite y ActivityWatch |

La idea de este proyecto es llevar un registro de cuánto tiempo estoy trabajando y en qué, sin tener que ir apuntándolo todo manualmente. Es una app para Mac que utiliza ActivityWatch y organiza la actividad por sesiones.

Puedes empezar y parar sesiones, consultar una línea temporal, generar informes y guardar copias. También tiene capturas, pero en el modo estricto deja de registrar cuando estás fuera de una sesión o en pausa. Todo se guarda en local.

Registro local de trabajo para macOS construido sobre ActivityWatch. Reúne sesiones, seguimiento de actividad, capturas e informes en una aplicación nativa.

La versión 0.1.0 incluye persistencia, copias de seguridad y un panel temporal. Revisa [las limitaciones conocidas](docs/KNOWN_LIMITATIONS.md) antes de utilizar sus informes como evidencia contractual.

[Así se ve](#así-se-ve) · [Por dónde empezaría](#por-dónde-empezaría) · [Cómo arrancarlo](#cómo-arrancarlo) · [Estado](#estado) · [Privacidad](#privacidad) · [Licencia](#licencia)

## Así se ve

**Historial**

![Sesiones agrupadas por día con el total de cada uno](docs/capturas/historial.webp)

**Privacidad**

![Ajustes de capturas y de seguimiento](docs/capturas/privacidad.webp)

**Tema oscuro**

![El resumen del día en oscuro](docs/capturas/hoy-oscuro.webp)

*Pantallas dibujadas con `make chosky-screens`, con sesiones inventadas y una carpeta de datos aparte.*

## Por dónde empezaría

Para ver cómo encajan las piezas, yo haría una sesión corta con un proyecto inventado, metería una pausa y miraría la línea temporal después. El apartado de privacidad cuenta cuándo entra en juego el modo estricto. Dejé también las limitaciones de los informes en la documentación.

## Cómo arrancarlo

Requisitos de desarrollo comprobados:

- macOS 26 arm64.
- Apple Command Line Tools con Swift 6.3.2.
- Sin Homebrew, Python, Node o Rust en tiempo de ejecución.

```bash
make chosky-test
make chosky-build
make chosky-package
```

Resultados:

- `dist/Chosky Worklog.app`
- `dist/Chosky-Worklog-arm64.dmg`
- `dist/checksums.txt`

## Estado

Versión 0.1.0. El núcleo nativo, las sesiones, la persistencia, las capturas,
ActivityWatch, los informes, los backups y el panel temporal están
implementados. Consulta [KNOWN_LIMITATIONS.md](docs/KNOWN_LIMITATIONS.md) antes
de usarla como evidencia contractual.

## Privacidad

El modo estricto está activado por defecto. Fuera de una sesión, y durante una
pausa, los watchers y las capturas se detienen. La aplicación no implementa
keylogging, audio, cámara, OCR, analytics, telemetría ni servicios cloud.

Los datos viven en:

```text
~/Library/Application Support/com.chosky.worklog/
```

## Licencia

El código nuevo de Chosky Worklog se distribuye bajo MPL-2.0 para mantener
compatibilidad con ActivityWatch. Los componentes upstream conservan sus
avisos; consulta [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
