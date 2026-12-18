# Dengue y continuidad de la atención de tuberculosis en el Perú (2018–2026)

Herramienta de apoyo a decisiones para la DPCTB: ¿el dengue desplazó las actividades de TB? y ¿dónde priorizar? Proyecto Capstone del Diplomado de Analítica Epidemiológica Avanzada (UPCH), Grupo 4, con la Unidad de TB del IMTAvH.

**Equipo:** Brandy Jesus Hector Loza Llanque, Mario Gonzalo Chavez Hermosilla, Gabriela Ana Lucia Quiñonez Jimenez. **Asesor:** César Ugarte-Gil.

## Qué contiene

| Carpeta | Contenido |
|---|---|
| `herramienta_web/` | Código que genera la herramienta web (`build.R`, `web.R`, `h_proto.html`, `meto/`) y la ventana de expertos (`h_exp.html`, `analisis_its/exp.R`) |
| `herramienta_web/analisis_its/` | Series interrumpidas y diferencia en diferencias, brecha estimada, dos índices, I de Moran y LISA |
| `herramienta_web/distritos/` | Vista distrital (1 891 distritos) |
| `analisis_R_Python/` | Integración del SIGTB, modelos dengue–TB, análisis multicriterio, validación |
| `monitor_shiny/` | Monitor metodológico en R Shiny |
| `datos_agregados/` | Solo tablas agregadas |
| `prototipo/` | `Prototipo_TB.html` y `expertos.html`: se abren con doble clic, sin internet (deben estar en la misma carpeta) |

## Métodos en una línea

Series interrumpidas cuasi-Poisson por establecimiento estable (tendencia, estacionalidad, COVID-19, epidemias 2023 y 2024) contra departamentos sin epidemia; brecha = esperado − observado; dos índices independientes (necesidad en TB, riesgo de disrupción); autocorrelación espacial distrital; pesos de expertos con AHP de Saaty y simulaciones.

## Reproducir

Requiere R 4.4 con `officer`, `sf`, `spdep`, `jsonlite`, `readxl`, `dplyr`, `tidyr`, `lme4`, `MASS`, `data.table`. Las rutas de los scripts son de la computadora del equipo: ajústelas. Los datos de origen (atenciones del SIGTB, casos de dengue) no están en este repositorio; `indices.json` y `distritos.json` son los agregados ya generados.

## Datos y privacidad

- **No** se incluyen listados individuales del SIGTB (casos y contactos) ni casos individuales de dengue; solo agregados. Los conteos de 1 a 4 casos por distrito se ocultan.
- No hay claves de API. El asistente con IA lee la clave de la variable de entorno `OPENAI_API_KEY` en el monitor Shiny; nunca la incluya en archivos ni en páginas públicas.
- Cifras de 2025 y 2026 preliminares. La prioridad es relativa, no una probabilidad de interrupción.

## Limitaciones

La brecha solo se calcula en 8 departamentos con epidemia clara; el distrito del SIGTB probablemente es el del establecimiento (por confirmar); varios criterios son departamentales; el mapa usa vectores, no Leaflet.

## Licencia

Pendiente: defina la licencia con la DPCTB y el IMTAvH antes de hacer público el repositorio.
