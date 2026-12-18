# Códigos del proyecto · Grupo 4

Repositorio en línea: no hay; el código se entrega completo en esta carpeta.

## Qué contiene esta carpeta

| Carpeta | Contenido |
|---|---|
| `analisis_R_Python/desarrollo_utb/` | Scripts por etapa (`03_control_calidad` a `13_poblacion`) y sus salidas agregadas (CSV/JSON) |
| `analisis_R_Python/analisis_utb/`, `nutricion/` | Análisis exploratorio y de nutrición |
| `monitor_shiny/` | Monitor metodológico en R Shiny (`app.R`, `vistas.R`, `chat.R`, `asistente.R`, `base.RData`, `www/`) |
| `herramienta_web/` | Fuente de la herramienta web: `h_proto.html`, `meto/` (versión metodológica), `build.R` y `web.R` (la generan) y los JSON de datos |
| `datos_agregados/` | Tablas del SIGTB agregadas por departamento y mes |

## Orden de ejecución (resumen)

1. `03_control_calidad` → `04_resolucion` → `05_paneles`: lectura, control de calidad y construcción de paneles.
2. `07_modelamiento` (modelos dengue–TB), `08_multicriterio_nbi` (motor de prioridad y sensibilidad), `09` a `11` (vulnerabilidad, validación y recalibración).
3. `12_sigtb/integrar.R` y `13_poblacion/preparar_poblacion.R`: integran el SIGTB y la población y generan `base.RData` del monitor.
4. `herramienta_web/build.R` y `web.R`: generan la herramienta web a partir de `h_proto.html`.

Requisitos: R 4.4 (paquetes usados en cada script) y Python 3 para algunos scripts de control de calidad.

## Lo que no se incluye (protección de datos)

- Los listados individuales del SIGTB (casos y contactos) y la base de atenciones por establecimiento recibidos por acceso a información pública. Son de nivel individual y no deben circular. Los scripts que los leen (`12_sigtb/integrar.R`) requieren esos archivos y no se pueden volver a ejecutar sin ellos; las salidas agregadas ya generadas sí están incluidas.
- Archivos comprimidos antiguos del monitor y carpetas de sesión (`rsconnect`, `.Rproj.user`).
- Claves de API: el monitor las lee de la variable de entorno `OPENAI_API_KEY`; ninguna clave está guardada en estos archivos.

## Vista distrital (nueva)

`herramienta_web/distritos/` contiene `agg.R` (casos de TB y dengue por distrito y año; lee los listados individuales, que no se incluyen), `geo.R` (población y límites distritales simplificados) y `out.R` (genera `distritos.json`, que sí se incluye). El archivo final solo tiene conteos por distrito y año; los de 1 a 4 casos se guardan como suprimidos. El distrito del SIGTB probablemente es el del establecimiento que notifica (por confirmar con la DPCTB).

## Series interrumpidas, índices y ventana de expertos (nuevo)

`herramienta_web/analisis_its/` contiene los scripts de R del análisis 2018–2026: `panel.R` y `at2.R` (panel establecimiento-mes de atenciones y sintomáticos), `dg.R` (dengue por distrito y mes), `its2_est.R` y `its_est.R` (series interrumpidas y diferencia en diferencias con establecimientos estables), `its3.R` (brecha por establecimiento y distrito), `idx.R` (dos índices, Moran y LISA; genera `indices.json`), `exp.R` (genera `expertos.html` desde `h_exp.html`) y `stats.R`. Las rutas son de la computadora del equipo y deben ajustarse; los archivos de atenciones y de dengue por caso no se incluyen. `indices.json` y `distritos.json` son agregados. En `Prototipo/` están `Prototipo_TB.html` y `expertos.html`: deben estar en la misma carpeta para que se enlacen.
