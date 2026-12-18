suppressMessages({library(data.table);library(jsonlite)})
P <- 'C:/Users/mario/OneDrive/Documentos/Diplomado/Capstone/UTB'
setwd(file.path(P,'TB_FINAL/UTB')); load('MonitorTB/base.RData')
O <- file.path(P,'Entregables_HTML/web'); dir.create(O, showWarnings=FALSE)
h <- fread('desarrollo_utb/12_sigtb/salidas/historico_tb.csv', encoding='UTF-8')
den <- h[, .(codigo=as.integer(codigo), anio, casos=ifelse(sin_registros %in% c(TRUE,1,'TRUE','1'), NA, casos))]
cat('dengue anual por año (suma, n territorios)\n'); print(den[, .(casos=sum(casos,na.rm=TRUE), n=sum(!is.na(casos))), by=anio])
ex <- copy(extra)
mon <- list(
  tb = tb[, .(codigo=as.integer(codigo), anio, captacion=round(captacion,4), examen=round(examen,4), contactos=round(contactos,4))],
  den = den,
  s = s[, .(codigo=as.integer(codigo), inicio=as.character(inicio), casos)],
  p = p[, .(codigo=as.integer(codigo), inicio=as.character(inicio), previstos, inferior, superior)],
  x = x[, .(codigo=as.integer(codigo), departamento, evaluacion, evento, probabilidad=round(probabilidad,4), ajustada=round(ajustada,4))],
  u = u, m = m, d = d[evaluacion==0],
  extra = ex)
write_json(mon, file.path(O,'monitor.json'), auto_unbox=TRUE, na='null', digits=6, dataframe='rows')
p2 <- copy(pts); p2[, nombre := gsub('""','"',nombre, fixed=TRUE)]
q <- lapply(split(p2, p2$tipo), function(z) list(x=round((z$lon+82)*20,2), y=round(-z$lat*20+4,2), c=as.integer(z$codigo), n=z$nombre))
write_json(q, file.path(O,'puntos.json'), auto_unbox=TRUE, na='null', digits=NA)
print(file.info(file.path(O,c('monitor.json','puntos.json')))$size)
