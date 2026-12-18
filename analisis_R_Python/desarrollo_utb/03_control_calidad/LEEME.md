# Auditoría UTB · 13 de diciembre de 2026
Abrir Auditoria.html junto a los CSV. La disponibilidad se evaluó para variables analíticas seleccionadas, no para todos los campos de los microdatos. El archivo huellas.csv identifica los archivos presentes antes de generar los resultados, excepto .DS_Store y desarrollo_utb. Una huella no constituye una validación de contenido.

## Reproducción
Desde UTB, con Python 3.12, pandas y openpyxl, ejecutar en orden los scripts del directorio desarrollo_utb/03_control_calidad. Usar una copia nueva para preservar los resultados de esta corrida.

1. extraer.py lee las dos hojas de dengue respetando la distribución de columnas de esta entrega. Genera agregados y huellas SHA-256. Verificar cambios de esquema antes de repetir.
2. auditar.py produce el detalle y controles desde los agregados, libros y CSV del proyecto. Las claves y denominadores se comprueban mediante aserciones.
3. informe.py completa el contraste de Lima, comprueba las 25 columnas, construye el resumen de cobertura para la matriz ampliada y genera la vista HTML.

## Alcance
El denominador de disponibilidad corresponde a registros esperados dentro de las ventanas de los archivos. No se reconstruyó un calendario externo de notificación. En 2025 humr carece de datos en las semanas 19 a 22 en las 26 series geográficas. No se rellenaron esos valores. Los datos de Lima en el clima histórico requieren resolver dos series incluso si figura Parcial. La matriz no certifica vigencia de los pronósticos ni precisión predictiva.

Se conserva la matriz ampliada de siete dimensiones como propuesta aprobada. cobertura_MCDA.csv describe insumos seleccionados sin calcular puntajes ni reemplazar criterios faltantes. Los 19 históricos aptos para pronóstico están definidos por la cobertura del libro y la indicación del equipo. La comparación de rangos requiere el mismo conjunto de territorios con criterios válidos. El archivo de contraste de 2026 no demuestra la equivalencia de eventos individuales.
