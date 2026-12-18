# UTB · Fases 1 y 2
Abrir Informe_UTB_fases_1_2.html sin conexión. Resultados del 14 de diciembre de 2026. CSV UTF-8 con coma y punto decimal. Importar codigo como texto.

## Reproducción en UTB
Desde desarrollo_utb/09_vulnerabilidad_validacion ejecutar en orden
1. Rscript 01_vivienda.R
2. Rscript 02_modelos.R
3. python3 03_validar.py
4. python3 04_informe.py

Requiere data.table, fixest, pandas y numpy. Los archivos fuente locales se enumeran en fuentes.json. El paquete excluye microdatos de hogares. El informe contiene texto editorial específico del corte y no debe reutilizarse sin revisar los resultados.

## Tablas
- nbi_2015_2025 contiene porcentaje ponderado, error estándar, IC95 %, CV, tamaño de muestra y conglomerados. precision y control_enaho documentan calidad y lectura.
- interacciones contiene los 36 modelos principales. La columna interaccion_10pp representa el cambio de la pendiente por diez puntos porcentuales del modificador o la razón entre razones en conteos. No extrapolar al interpretar indicadores poco frecuentes. modelos_sensibilidad conserva ajustes alternativos con soporte suficiente. En CV valido se omiten modelos con menos de 40 observaciones o diez territorios. influencia retira territorios presentes con presión válida por turno para los casos nuevos. contraste_interno distingue media territorial y desvío en el periodo de estimación.
- trazabilidad_25 resume la evaluación central. puestos_y_resultados conserva todos los escenarios y aportes. Las columnas faltantes listan campos inhabilitantes antes de acceder al desenlace. Los datos ausentes en dimensiones inactivas no recibieron puntaje.
- metricas_por_corte y validacion_resumen distinguen métodos, variantes y desenlaces. vp, fp, vn y fn son verdaderos positivos, falsos positivos, verdaderos negativos y falsos negativos. base es la proporción de deterioros verificados. VPP es el porcentaje de plazas evaluables del grupo de cinco que presentó deterioro. severidad compara puestos con los rangos promedio de las tres pérdidas. incertidumbre_auc contiene percentiles de remuestreo territorial condicionado a las puntuaciones disponibles.
- semanal usa incidencia acumulada de SE 44–47. anual usa incidencia de todo el año. Los sufijos anterior y vivienda sustituyen NBI general por hacinamiento o NBI habitacional. El sufijo iguales aplica pesos iguales por dimensión. estable usa cinco dimensiones sin nutrición ni ambiente. Los escenarios de rezago desplazan los datos estructurales un año y no incorporan CENEPRED. El comparador Dengue ordena por incidencia en el mismo grupo elegible. Los resultados son exploratorios y no validan directamente las proyecciones 2026–2027.
