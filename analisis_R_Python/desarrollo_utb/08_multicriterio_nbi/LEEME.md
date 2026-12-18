# Matriz multicriterio UTB · 13 de diciembre de 2026

Abrir Panel_UTB.html en Chrome, Safari o un navegador moderno. Es autónomo y no envía datos. panel.html es la plantilla de desarrollo, sin datos incrustados.

## Sesión de expertos
1. Revisar la base estricta y los indicadores antes de acordar los pesos. Usar alias sin información personal. Cada perfil almacena siete pesos. Cualquier suma positiva es válida y se normaliza a 100 %.
2. Guardar cada valoración con alias propio y exportar el JSON antes de cerrar. Para trabajar por separado, reunir archivos con alias distintos e importarlos en la misma sesión. Los duplicados por alias no se añaden. expertos_ejemplo.json contiene datos ficticios para prueba.
3. Revisar mínimos, máximos y medias. Aplicar media usa una media aritmética de los pesos ya normalizados con igual voto por participante. Los cambios de indicadores y fuente son comunes, no se guardan dentro del perfil. El consenso no constituye validación epidemiológica.
4. Calcular y descargar ambas matrices con la configuración efectiva. El selector de comparación común recalcula rangos sobre el mismo grupo. Para evaluar estabilidad cambiar intervalo, semilla o réplicas, manteniendo constantes las demás decisiones.

## Resultados
Las dos matrices predeterminadas incluyen puntajes, índices de 0 a 100, aportes en puntos, puestos y motivos de exclusión. Cada dimensión pesa una vez. Los porcentajes de pertenencia a los cinco primeros describen estabilidad frente a variación de ponderaciones, condicionada a los datos y al grupo. El archivo simulaciones_puestos resume cada distribución. Los puestos de horizontes con distinto universo no deben compararse directamente.

Sensibilidad_top5 (archivo sensibilidad_top5.csv) y matrices_escenarios.csv contienen once escenarios, dos horizontes y 5.000 réplicas por combinación. La misma semilla permite comparar escenarios mediante sorteos comunes. Se varía un aspecto por escenario. La base original es solo una comprobación. Las ventanas de dengue siguen exigiendo cuatro semanas y el pronóstico exige historial modelable. ND no equivale a cero.
 
El desempeño promedia los percentiles invertidos de captación, examen de SR y examen de contactos. La capacidad hace lo propio con personal médico y de enfermería del primer nivel. La dimensión social promedia los percentiles de pobreza monetaria de personas y hogares con una o más NBI. El escenario anterior usa pobreza y hacinamiento. El escenario vivienda sustituye NBI general por la unión de NBI1, NBI2 y NBI3. La exposición ambiental promedia los percentiles de inundación y movimientos en masa, inicialmente entre población clasificada. Los cambios y los límites alternativos se ofrecen como escenarios. El peso nutricional del 5 % es experimental. Todas las estimaciones de delgadez son referenciales.

## Reproducción
Con datos.json incluido basta ejecutar node generar.cjs en esta carpeta. El programa genera el panel, prueba los balances de frecuencias y vuelve a calcular las matrices. Ejecutar python3 verificar.py con pandas y numpy comprueba por una vía independiente los puntajes y el orden de los dos escenarios predeterminados. Para reconstruir datos.json desde UTB, ejecutar primero python3 preparar.py en la estructura original con 05_paneles/insumos_mcda.csv, 04_resolucion/tb_fuente.csv y analisis_utb/peru.geojson. Sus huellas se incluyen en datos.json. Revisar los cortes y textos antes de actualizar las fuentes.

## Actualización de vivienda
Ejecutar Rscript vivienda.R antes de preparar.py para regenerar vivienda_2025.csv con data.table y el archivo ENAHO 2025 del módulo 01. FACTOR07 pondera hogares. Se usa el estimador de precisión de nutricion/analisis.R con conglomerados y estratos. Las definiciones NBI1–NBI5 corresponden al diccionario del módulo, páginas 25–26. Las categorías no son excluyentes. NBI1 corresponde a vivienda inadecuada, NBI2 a hacinamiento, NBI3 a ausencia de servicios higiénicos, NBI4 a niños que no asisten a la escuela y NBI5 a alta dependencia económica. vivienda es un agregado analítico de las tres primeras. nbi incluye las cinco. La inclusión de estos indicadores describe vulnerabilidad territorial y no estima causalidad.
