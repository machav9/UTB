# Recalibración y utilidad operativa

Datos de predicciones temporales de la fase 10, variante anual. El modelo de procesos se eligió exploratoriamente en esa fase. La evaluación no es una validación externa. En cada año de 2023 a 2025 se corrige el intercepto mediante regresión logística con el logit inicial como offset y pendiente fija en uno. Se utilizan únicamente desenlaces verificados de cortes anteriores desde 2022. El primer año sirve de arranque.

De 61 predicciones se verificaron 56 y se observaron 24 deterioros. El valor 0 en la columna evaluacion identifica el conjunto de los tres años. El Brier fue 0,232 antes del ajuste y 0,264 después. La recalibración redujo el error en 2023 y 2024 pero lo elevó a 0,329 en 2025, de cierre provisional. La frecuencia observada fue 42,9 %, la inicial 53,5 % y la ajustada 21,7 %. La corrección resultó excesiva. No se recomienda automatizar alertas.

Con cinco cupos por año se verificaron 14 de 15 selecciones en cada estrategia. Procesos identificó 10 de los 24 deterioros y la matriz histórica 9. Las selecciones se hicieron antes de excluir desenlaces ausentes. La recalibración no modifica el orden. No se ha demostrado superioridad. Las matrices operativas de cuatro semanas tienen un horizonte distinto al de esta comparación anual.

La curva calcula beneficio neto como verdaderos positivos por observación menos falsos positivos por observación multiplicados por p/(1−p). Los umbrales exploratorios van de 10 % a 80 % en pasos de 5 puntos. Al 30 % el beneficio fue 0,199 inicialmente, 0,066 tras recalibrar y 0,184 al intervenir en todos. No se seleccionó un umbral con estos datos. Falta valorar costos locales, validar prospectivamente y consolidar 2025.

Para reproducir el análisis estadístico con R y data.table ejecute evaluar.R dentro de esta carpeta. El archivo ../10_predictivo/predicciones.csv es la entrada. Los demás scripts preparan el dashboard y las pruebas en el proyecto completo.
