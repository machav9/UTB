# Fase 12 · Integración de los datos del SIGTB (acceso a información pública)

16 de diciembre de 2026. Cambios aplicados en `MonitorTB` local; **no se publicó** en Posit.

## Reproducir (desde `TB_FINAL/UTB`)

    Rscript --encoding=UTF-8 desarrollo_utb/12_sigtb/integrar.R verificar   # reproduce las cifras con la base anterior
    Rscript --encoding=UTF-8 desarrollo_utb/12_sigtb/integrar.R
    Rscript --encoding=UTF-8 desarrollo_utb/12_sigtb/validacion.R

Requiere R con data.table, jsonlite, V8 y sandwich. Los insumos de esta carpeta son agregados; no contiene registros individuales.

## Qué cambió

| Dato | Ahora |
|---|---|
| Atenciones, SR identificados y examinados, 2018-2025 | SIGTB (archivo de detección) |
| Morbilidad y casos nuevos | SIGTB (listado de casos). Casos nuevos = Nuevo + Recaída + sin dato, que reproduce la base anterior |
| Contactos censados y examinados | **Base anterior**: el listado SAIP no tiene fecha |
| Exclusiones de la base estricta | Se mantienen, salvo Huancavelica 2025 (atenciones corregidas de 25 a 1,59 millones) |
| Dengue, personal, pobreza, NBI, nutrición, CENEPRED | Sin cambios |

Detalle celda por celda: `salidas/cambios_celdas.csv`.

## Resultados

- **Observada:** Loreto 69,6 · La Libertad 66,5 · Ucayali 66,4 · Lambayeque 65,3 · Madre de Dios 58,6. Piura pasa del puesto 5 al 6. Siguen 16 territorios evaluables.
- **Prospectiva:** Ucayali 74,1 · Loreto 71,8 · La Libertad 59,9 · Piura 57,4 · Madre de Dios 56,8. Sin cambios de orden. 15 evaluables.
- **Validación:** AUC del índice de procesos 0,70 (antes 0,72); matriz 0,66 (antes 0,67).
- **Efectos anuales del dengue:** los tres intervalos siguen incluyendo cero.

## Cambios en el monitor

- `base.RData`, `www/expertos.html` y `www/validacion.html` regenerados.
- Pestaña Tuberculosis: serie mensual 2018-2025 (casos hasta junio de 2026) y tabla de tratamiento y contactos por departamento.
- Textos de fuentes y de validación actualizados.
- `validacion.html` es ahora una versión resumida (comparación de modelos, AUC por año, cinco primeros). Las secciones interpretativas anteriores están en el respaldo.

## Sin actualizar

Informes estáticos de las fases 03-10, `analisis_utb/Dashboard.html`, `Inventario_UTB.html`, planes y `MonitorTB_Posit.zip` (el paquete nuevo es `MonitorTB_Posit_sigtb.zip`). Sus scripts usan Python, que no está instalado en este equipo.

## Antes de publicar

La versión publicada en Posit es **más reciente** que esta carpeta (tiene pestañas Expertos y Equipo, ponderación AHP y otro diseño). Publicar desde aquí las perdería. Primero hay que aplicar la fase 12 sobre el código vigente.

Respaldo del monitor previo: `respaldo/MonitorTB`.
