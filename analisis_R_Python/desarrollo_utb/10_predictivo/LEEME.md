# Fase 10 · Predicción del deterioro de actividades de TB

Extensión del plan después de la validación histórica de la matriz. Abrir informe.html en el navegador. Para reproducir, conservar la estructura del ZIP y ejecutar desde 10_predictivo con R (data.table y glmnet) y Python (pandas y NumPy).

    Rscript 01_ajuste.R >advertencias.txt 2>&1
    python3 02_evaluacion.py
    python3 03_informe.py

Se contrasta el desenlace reconstruido en el histórico de TB con la fase 9. En cada corte se exige puntaje disponible y para entrenar se exige resultado conocido. Las tres variables de procesos se estandarizan con media y desviación muestral del entrenamiento, se promedian y se vuelve a estandarizar el índice. El logaritmo de dengue y la matriz se estandarizan por separado. La regresión logística ridge tiene intercepto libre y penalización fija. Cada ajuste usa desenlaces de 2020 hasta el año previo al evaluado. La cobertura semanal se refiere a la exposición, el horizonte sigue siendo anual.

predicciones.csv contiene los puestos por variante, modelo y año, con desempate por código. Un evento vacío indica seguimiento incompleto. Los CSV de comparación incluyen análisis sin el primer y último año de evaluación, sin modificar entrenamientos. top_resumen.csv permite comparar cupos de 3, 5 y 10 por año. Las probabilidades son experimentales. No sumarlas a la matriz ni interpretar los puestos como prioridades actuales. El chat deberá indicar año, cobertura y carácter retrospectivo al comunicar estos resultados.
