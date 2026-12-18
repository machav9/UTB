# UTB · Análisis exploratorio del 13 de diciembre de 2026
Abrir Informe_UTB.html en un navegador. El informe incluye los datos de visualización y funciona sin conexión. Seleccionar un territorio en mapas o tablas abre su ficha. El selector de resultado cambia los contrastes históricos, la tendencia y la sensibilidad. El mapa de calor usa su propio selector.

## Archivos de análisis
- serie_departamental y resumen_anual contienen los indicadores y la distribución territorial anual. Los percentiles dan igual peso a cada territorio válido.
- perfil_25 contiene la situación reciente de cada departamento. C y P se cuentan solo para ventanas completas. El total de ventanas completas no es un total nacional.
- contrastes_departamentales y sensibilidad_exploratoria permiten auditar los escenarios. Seleccionar periodo, indicador, versión y escenario antes de resumir. El análisis central corresponde a estricta, observados y 2018–2025. Se excluyen empates en el corte del segundo año de cada extremo. Los cambios de elegibilidad pueden modificar la composición.
- cambios_anuales conserva intervalos contiguos. Filtrar dirección distinta de Sin par y resultado presente. Las diferencias usan año final menos año anterior. captacion_2019_2025 compara los mismos territorios en ambos años.
- confirmados_sensibilidad vuelve a seleccionar años por incidencia de confirmados, manteniendo la base estricta. dengue_se44_47 y clima_44_47 contrastan temporadas equivalentes. La lluvia usa acumulados y la temperatura y humedad medias semanales. Unidades originales pendientes de validación.
- Los códigos departamentales se importan como texto. Un campo vacío representa ausencia de valor utilizable. No convertirlo en cero.

## Reproducción
Desde el proyecto original usar Python 3 con pandas y numpy para ejecutar desarrollo_utb/06_exploratorio/analizar.py. Requiere 05_paneles y analisis_utb/peru.geojson. fuentes.json registra las huellas de los insumos. La plantilla contiene interpretación editorial propia de este corte. Si se cambian los datos hay que revisar esas conclusiones y las pruebas antes de emitir una nueva versión.
