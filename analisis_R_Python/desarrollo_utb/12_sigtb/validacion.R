# Página de validación (equivale a las métricas de 10_predictivo/02_evaluacion.py).
# Desde TB_FINAL/UTB, después de integrar.R. Con "verificar" compara con las cifras originales.
suppressPackageStartupMessages(library(data.table))
verificar <- "verificar" %in% commandArgs(TRUE)
N <- 'desarrollo_utb/12_sigtb'
a <- fread(file.path(N, if (verificar) 'verificacion' else 'salidas', 'predicciones.csv'), encoding='UTF-8')
auc <- function(e,s) { m <- sum(e); n <- length(e); (sum(rank(s)*e)-m*(m+1)/2)/m/(n-m) }
anual <- a[!is.na(evento), .(n=.N, eventos=sum(evento), auc=auc(evento,orden), brier=mean((probabilidad-evento)^2), estimado=mean(probabilidad)), by=.(variante,modelo,evaluacion)]
res <- anual[, .(n=sum(n), eventos=sum(eventos), auc=mean(auc), brier=weighted.mean(brier,n), estimado=weighted.mean(estimado,n)), by=.(variante,modelo)]
res[, observado := eventos/n]
if (verificar) {
  o <- fread('desarrollo_utb/10_predictivo/comparacion.csv', encoding='UTF-8')[periodo=='Completa']
  m <- merge(res, o, by=c('variante','modelo'))
  cat('AUC, diferencia máxima', max(abs(m$auc-m$auc_media)), '| Brier', max(abs(m$brier.x-m$brier.y)), '\n'); quit(save='no')
}
f <- function(x,k=3) formatC(x, format='f', digits=k, decimal.mark=',')
tabla <- function(h, filas) paste0('<div class="scroll"><table><tr>', paste0('<th>',h,'</th>',collapse=''), '</tr>',
  paste(apply(filas,1,function(r) paste0('<tr>',paste0('<td>',r,'</td>',collapse=''),'</tr>')), collapse=''), '</table></div>')
r <- res[variante=='anual'][order(-auc)]
t1 <- tabla(c('Modelo','Verificadas','Deterioros','AUC media','Brier','Riesgo estimado','Frecuencia observada'),
  as.matrix(r[,.(modelo, n, eventos, f(auc), f(brier), f(estimado), f(observado))]))
y <- dcast(anual[variante=='anual' & modelo %in% c('Procesos','MCDA','Dengue')], evaluacion~modelo, value.var='auc')
t2 <- tabla(c('Año evaluado','Procesos','Matriz (MCDA)','Dengue'), as.matrix(y[,.(evaluacion, f(Procesos), f(MCDA), f(Dengue))]))
top <- a[variante=='anual' & modelo %in% c('Procesos','MCDA') & !is.na(evento), .(sel=sum(puesto<=5), aciertos=sum(evento[puesto<=5])), by=modelo]
t3 <- tabla(c('Modelo','Seleccionados verificados','Aciertos','Precisión'), as.matrix(top[,.(modelo, sel, aciertos, paste0(f(100*aciertos/sel,1),' %'))]))
p <- res[variante=='anual']
html <- paste0('<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>UTB · Validación temporal</title>',
'<style>body{font:16px/1.55 system-ui,sans-serif;color:#23222a;max-width:980px;margin:auto;padding:28px}h1,h2{font-family:Cambria,Georgia,serif;color:#8c1d2c}.call{background:#fdf2da;border-left:5px solid #e8a317;padding:14px 18px}.scroll{overflow:auto}table{width:100%;border-collapse:collapse;font-size:14px;font-variant-numeric:tabular-nums}th{background:#8c1d2c;color:#fff}th,td{padding:9px;text-align:right;border-bottom:1px solid #e4e1e6}th:first-child,td:first-child{text-align:left}small{color:#6b6874}</style>',
'<small>UTB / VALIDACIÓN TEMPORAL 2022–2025 / DATOS DEL SIGTB</small><h1>¿Dónde podrían deteriorarse las actividades de TB al año siguiente?</h1>',
'<p class="call"><b>Evidencia limitada; no usar las probabilidades como umbrales de intervención.</b> El modelo de procesos tuvo un AUC medio de ', f(p[modelo=='Procesos']$auc,2), ' y la matriz de ', f(p[modelo=='MCDA']$auc,2), '. El de procesos estimó en promedio un riesgo de ', f(100*p[modelo=='Procesos']$estimado,1), ' % frente a ', f(100*p[modelo=='Procesos']$observado,1), ' % observado.</p>',
'<p>El evento es la caída de al menos dos de tres indicadores respecto del año previo: captación de sintomáticos respiratorios, porcentaje examinado y porcentaje de contactos examinados. Una caída no prueba desplazamiento por dengue.</p>',
'<h2>Comparación de modelos (presión anual de dengue)</h2>', t1, '<h2>AUC por año</h2>', t2, '<h2>Cinco primeros puestos de cada año</h2>', t3,
'<p><small>Atenciones, sintomáticos y casos: SIGTB obtenido por acceso a información pública (2025 preliminar). Contactos: base anterior, porque el listado entregado no tiene fecha. La versión previa de esta página, con la base anterior, se conserva en desarrollo_utb/12_sigtb/respaldo.</small></p></html>')
writeLines(enc2utf8(html), 'MonitorTB/www/validacion.html', useBytes=TRUE)
print(r[,.(modelo,n,eventos,auc=round(auc,3),brier=round(brier,3))])
