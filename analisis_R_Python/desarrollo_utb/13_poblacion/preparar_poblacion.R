# Suma la población distrital por departamento. Ejecutar desde TB_FINAL/UTB.
# Fuentes en ../../data/poblacional: quinquenal 2019-2025 (.rds) y 2026 (.xlsx).
# Son proyecciones por distrito, no el conteo del Censo 2025.
suppressPackageStartupMessages({library(data.table);library(readxl)})
dir <- '../../data/poblacional'
sumar <- function(z) { k <- grep('^[mf]_', names(z), value=TRUE); stopifnot(length(k)==34); rowSums(sapply(z[,k,drop=FALSE], as.numeric), na.rm=TRUE) }
a <- as.data.frame(readRDS(file.path(dir,'pob_quinq_19_25.rds')))
b <- as.data.frame(read_excel(file.path(dir,'pob_2026.xlsx')))
p <- rbind(data.table(departamento=a$departamento, anio=a$ano, poblacion=sumar(a), fuente='pob_quinq_19_25.rds'),
           data.table(departamento=b$DEPARTAMENTO, anio=2026, poblacion=sumar(b), fuente='pob_2026.xlsx'))
p <- p[!is.na(departamento), .(poblacion=sum(poblacion)), by=.(departamento, anio, fuente)]
stopifnot(all(p[, .N, by=anio]$N==25))
fwrite(p[order(anio,departamento)], 'desarrollo_utb/13_poblacion/poblacion_departamento.csv')
print(p[, .(total=sum(poblacion)), by=anio][order(anio)])
