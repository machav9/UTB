# Para publicar el monitor con los datos del SIGTB

Tu versión publicada es más reciente que la copia sobre la que trabajamos, así que **no copies nuestro `MonitorTB` encima del tuyo**. Aplica la integración sobre tu código.

## Pasos

1. Haz una copia de tu proyecto vigente.
2. Copia la carpeta `12_sigtb` del paquete dentro de `desarrollo_utb/`. Si ya tienes una carpeta `12_sigtb/respaldo`, elimínala o renómbrala: el script toma de ahí el `base.RData` de partida.
3. Desde la raíz del proyecto (donde está `MonitorTB`):

       Rscript --encoding=UTF-8 desarrollo_utb/12_sigtb/integrar.R verificar
       Rscript --encoding=UTF-8 desarrollo_utb/12_sigtb/integrar.R sin-panel

   El primero debe dar diferencias cercanas a cero. Si no, tus insumos o tu motor cambiaron: detente y revisa antes del segundo.
4. Incorpora a mano los cambios de `cambios_app.patch` en tus `app.R` y `vistas.R` (serie mensual, tabla de tratamiento y contactos, textos de fuentes).
5. Prueba la app en local y publica.

Requiere R con data.table, jsonlite, V8 y sandwich.

## Lo que el script no hace por ti

- **Panel de expertos:** con `sin-panel` no se toca, y **seguirá mostrando los datos anteriores**. Regenera tu panel con el `salidas/datos.json` que crea el script.
- **Matriz y motor:** el script usa `08_multicriterio_nbi/motor.js` y `datos.json`. Si tu versión usa otros (por ejemplo, con AHP), apunta el script a ellos.
- **Página de validación:** `validacion.R` reemplaza `www/validacion.html` por una versión resumida. Ejecútalo solo si la quieres; si no, actualiza las cifras en la tuya (AUC: procesos 0,70; matriz 0,66).
- **Pestaña Equipo** y lo demás que hayas añadido no cambia.

## Para revisar antes de publicar

- Los contactos siguen con la base anterior (el listado del SIGTB no tiene fecha).
- 2025 es preliminar.
- San Martín: los establecimientos que reportan sintomáticos pasaron de 334 (2019) a 62 (2025); posible subregistro.
- Observada: Madre de Dios pasa al 5.º puesto y Piura al 6.º.
- El paquete solo contiene agregados. No subas los listados de casos ni de contactos a Posit ni al asistente de IA.
