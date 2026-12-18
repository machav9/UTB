# Integra los datos del SIGTB (acceso a información pública) en el monitor.
# Ejecutar desde TB_FINAL/UTB:   Rscript desarrollo_utb/12_sigtb/integrar.R
# Con el argumento "verificar" reproduce las cifras originales con la base anterior y no escribe en MonitorTB.
suppressPackageStartupMessages({library(data.table);library(jsonlite);library(V8);library(sandwich)})
setDTthreads(1)
verificar <- "verificar" %in% commandArgs(TRUE)
UTB <- getwd(); stopifnot(dir.exists('MonitorTB'))
DEV <- file.path(UTB,'desarrollo_utb'); N <- file.path(DEV,'12_sigtb')
OUT <- file.path(N, if (verificar) 'verificacion' else 'salidas'); dir.create(OUT, showWarnings=FALSE)
rd <- function(...) fread(file.path(DEV,...), encoding='UTF-8', na.strings=c('','NA'))
norm <- function(x) toupper(iconv(x,'UTF-8','ASCII//TRANSLIT'))

## 1. Base anual ----------------------------------------------------------------
fuente <- rd('04_resolucion','tb_fuente.csv')
estricto <- rd('04_resolucion','tb_estricto.csv')
hist <- rd('05_paneles','historico_tb.csv')
json <- fromJSON(file.path(DEV,'08_multicriterio_nbi','datos.json'), simplifyVector=FALSE)

mensual <- fread(file.path(N,'departamento_mes.csv'), encoding='UTF-8')
codigos <- unique(fuente[,.(codigo=as.integer(codigo), clave=norm(departamento))])
mensual[, clave := norm(departamento)]
mensual <- merge(mensual, codigos, by='clave'); stopifnot(uniqueN(mensual$codigo)==25)

# Casos nuevos y recaídas, incluidos sin dato de condición (reproduce la definición anterior).
casos <- fromJSON(file.path(N,'casos_condicion.json'))
casos <- data.table(casos)
casos[, codigo := codigos$codigo[match(norm(departamento), codigos$clave)]]
anual <- mensual[anio<=2025, .(atenciones_mayores_15=sum(atenciones_15a), sr_identificados=sum(sri), sr_examinados=sum(sr_examinados)), by=.(codigo,anio)]
anual <- merge(anual, casos[anio<=2025,.(codigo,anio,morbilidad_total,casos_nuevos)], by=c('codigo','anio'))
stopifnot(nrow(anual)==200)
campos <- c('atenciones_mayores_15','sr_identificados','sr_examinados','morbilidad_total','casos_nuevos')

recalcular <- function(z) {
  z[, captacion := 100*sr_identificados/atenciones_mayores_15]
  z[, examen := 100*sr_examinados/sr_identificados]
  z[, diagnostico := 1e5*casos_nuevos/poblacion]
  z[]
}
# Cambios celda por celda y exclusiones que dejan de aplicar.
log <- melt(fuente[,c('departamento','codigo','anio',campos),with=FALSE], id.vars=1:3, variable.name='campo', value.name='anterior')
nuevo_l <- melt(anual, id.vars=1:2, measure.vars=campos, variable.name='campo', value.name='sigtb')
log <- merge(log, nuevo_l, by=c('codigo','anio','campo'))
log[, cambio_pct := 100*(sigtb/anterior-1)]
alerta <- rd('04_resolucion','decisiones_TB.csv')
alerta[, codigo := codigos$codigo[match(norm(departamento), codigos$clave)]]
alerta <- alerta[campo %in% campos]
alerta <- merge(alerta, log[,.(codigo,anio,campo,sigtb,cambio_pct)], by=c('codigo','anio','campo'), all.x=TRUE)
alerta[, levantada := !is.na(cambio_pct) & abs(cambio_pct)>20]   # el SIGTB cambia la cifra cuestionada

if (!verificar) {
  for (z in list(fuente, estricto, hist)) {
    z[, codigo := as.integer(codigo)]
  }
  poner <- function(z, excluir) {
    i <- anual[z, on=.(codigo,anio), which=TRUE]; stopifnot(!anyNA(i))
    for (k in campos) z[, (k) := as.numeric(anual[[k]][i])]
    if (excluir) for (j in seq_len(nrow(alerta))) { a <- alerta[j]
      if (!a$levantada) z[codigo==a$codigo & anio==a$anio, (a$campo) := NA_real_] }
    recalcular(z)
  }
  # Población por departamento (13_poblacion): 2025 para TB; 2026 para dengue y personal.
  pob <- fread(file.path(DEV,'13_poblacion','poblacion_departamento.csv'), encoding='UTF-8')
  pob[, codigo := codigos$codigo[match(norm(departamento), codigos$clave)]]; stopifnot(!anyNA(pob$codigo))
  pob_de <- function(cod, a) { v <- pob[codigo==cod & anio==a]$poblacion; stopifnot(length(v)==1); v }
  for (z in list(fuente, estricto, hist)) for (cod in unique(z$codigo)) z[codigo==cod & anio==2025, poblacion := pob_de(cod,2025)]
  fuente <- poner(fuente, FALSE); estricto <- poner(estricto, TRUE); hist <- poner(hist, TRUE)
  tasa <- function(n, p, base) if (is.null(n)) NA_real_ else base*n/p
  for (i in seq_along(json$data)) {
    q <- json$data[[i]]; cod <- as.integer(q$codigo); p25 <- pob_de(cod,2025); p26 <- pob_de(cod,2026)
    q$poblacion_2025 <- p25; q$poblacion_orig <- p25; q$poblacion_2026 <- p26
    for (s in c('observado','previsto')) q[[paste0(s,'_100mil_ref2025')]] <- q[[paste0(s,'_orig')]] <- tasa(q[[paste0(s,'_4s')]], p26, 1e5)
    for (s in c('medicos','enfermeros')) q[[paste0(s,'_10mil_ref2025')]] <- q[[paste0(s,'_orig')]] <- tasa(q[[paste0(s,'_primer_nivel_2026')]], p26, 1e4)
    json$data[[i]] <- q
  }
  hist[, `:=`(sr_100mil=1e5*sr_identificados/poblacion, atenciones_100mil=1e5*atenciones_mayores_15/poblacion)]
  # Matriz: niveles 2025, cambio frente a 2022-2024 y variante "original" (sin exclusiones).
  for (i in seq_along(json$data)) {
    cod <- as.integer(json$data[[i]]$codigo)
    e <- estricto[codigo==cod]; f <- fuente[codigo==cod & anio==2025]
    for (k in c('captacion','examen','diagnostico')) {
      v <- e[anio==2025][[k]]
      json$data[[i]][[paste0(k,'_2025')]] <- if (is.finite(v)) v else NA
      json$data[[i]][[paste0(k,'_orig')]] <- f[[k]]
      if (k!='diagnostico') {
        prev <- e[anio %in% 2022:2024][[k]]; d <- v - if (sum(is.finite(prev))==3) median(prev) else NA_real_
        json$data[[i]][[paste0('delta_',k,'_pp')]] <- if (is.finite(d)) d else NA
      }
    }
    rev <- json$data[[i]]$campos_en_revision_2025
    if (!is.null(rev)) {
      quita <- alerta[codigo==cod & anio==2025 & levantada==TRUE]$campo
      queda <- setdiff(strsplit(rev,'|',fixed=TRUE)[[1]], quita)
      json$data[[i]]$campos_en_revision_2025 <- if (length(queda)) paste(queda,collapse='|') else NA
    }
  }
}

## 2. Matriz multicriterio (mismo motor.js del panel) ---------------------------
ctx <- v8()
datos_txt <- toJSON(json, auto_unbox=TRUE, na='null', null='null', digits=NA)
ctx$eval(paste(readLines(file.path(DEV,'08_multicriterio_nbi','motor.js'), encoding='UTF-8'), collapse='\n'))
ctx$eval(paste0('var BASE=', datos_txt, ';'))
prioridad <- list()
for (lado in c('observado','previsto')) {
  txt <- ctx$eval(sprintf("csv(matrix(evaluate(BASE.data,standard,'%s'),standard))", lado))
  con <- file(file.path(OUT, paste0('prioridad_',lado,'.csv')), 'wb'); writeBin(charToRaw(enc2utf8(txt)), con); close(con)
  prioridad[[lado]] <- fread(file.path(OUT, paste0('prioridad_',lado,'.csv')), encoding='UTF-8')
}
r <- rbindlist(prioridad)

## 3. Matriz histórica (réplica en R de 09_vulnerabilidad_validacion/03_validar.py)
d <- copy(hist); d[, codigo := as.integer(codigo)]
w <- rd('05_paneles','semanal.csv'); w[, codigo := as.integer(codigo)]
amb <- rd('05_paneles','ambiente.csv'); amb[, codigo := as.integer(codigo)]
amb <- dcast(amb, codigo~peligro, value.var='pct_solo_clasificados')
sea <- w[se>=44 & se<=47, .(casos_44_47 = if (sum(!is.na(casos))>=4) as.numeric(sum(casos,na.rm=TRUE)) else NA_real_), by=.(codigo,anio)]
d <- merge(d, sea, by=c('codigo','anio'), all.x=TRUE)
d[, semanal := 1e5*casos_44_47/poblacion]
k <- c('captacion','examen','contactos')
corte <- function(t) d[anio==t][order(codigo)]
puntuar <- function(t, modo) {
  g <- merge(corte(t), amb, by='codigo', all.x=TRUE)
  expo <- if (modo=='semanal') 'semanal' else 'incidencia'
  grupos <- list(dengue=expo, carga='diagnostico', desempeno=k, capacidad=c('enfermeria_10mil','medicos_10mil'), social=c('pobreza','nbi'), nutricion='delgadez')
  pesos <- c(dengue=25,carga=15,desempeno=20,capacidad=15,social=10,nutricion=5)
  if (t>=2024) { grupos$ambiente <- c('inundacion','movimientos'); pesos['ambiente'] <- 10 }
  cols <- unlist(grupos, use.names=FALSE)
  ok <- complete.cases(as.data.frame(g)[,cols]); a <- as.data.frame(g)[ok,]; stopifnot(nrow(a)>5)
  ap <- sapply(names(grupos), function(j) {
    p <- sapply(grupos[[j]], function(col) { x <- a[[col]]; if (j %in% c('capacidad','desempeno')) x <- -x; (rank(x)-1)/(nrow(a)-1) })
    100*pesos[[j]]/sum(pesos[names(grupos)])*rowMeans(as.matrix(p))
  })
  out <- data.table(codigo=g$codigo, departamento=g$departamento, corte=t, evaluacion=t+1L, variante=modo, puntaje=NA_real_, presion=g[[expo]])
  out[ok, puntaje := rowSums(ap)]
  out
}
resultados <- function(t) {
  a <- corte(t); b <- corte(t+1); stopifnot(identical(a$codigo,b$codigo))
  ch <- as.data.frame(b)[,k]-as.data.frame(a)[,k]
  data.table(codigo=a$codigo, deterioro=as.integer(rowSums(ch<0)>=2))   # NA si falta algún indicador
}
puestos <- rbindlist(lapply(c('semanal','anual'), function(m) rbindlist(lapply(2019:2024, function(t) merge(puntuar(t,m), resultados(t), by='codigo')))))
fwrite(puestos, file.path(OUT,'puestos_y_resultados.csv'), bom=TRUE)

## 4. Modelos predictivos y recalibración (scripts originales, con rutas redirigidas)
fwrite(d[,setdiff(names(d),c('casos_44_47','semanal')),with=FALSE], file.path(OUT,'historico_tb.csv'), bom=TRUE)
correr <- function(script, cambios) {
  s <- paste(readLines(file.path(DEV,script), encoding='UTF-8'), collapse='\n')
  for (c in names(cambios)) { stopifnot(grepl(c,s,fixed=TRUE)); s <- sub(c,cambios[[c]],s,fixed=TRUE) }
  old <- setwd(OUT); on.exit(setwd(old))
  invisible(capture.output(eval(parse(text=s), new.env(parent=globalenv()))))
}
correr('10_predictivo/01_ajuste.R', c("'../05_paneles/historico_tb.csv'"="'historico_tb.csv'",
  "'../09_vulnerabilidad_validacion/puestos_y_resultados.csv'"="'puestos_y_resultados.csv'",
  "capture.output(sessionInfo(),file='entorno.txt')"=""))
correr('11_recalibracion/evaluar.R', c("'../10_predictivo/predicciones.csv'"="'predicciones.csv'",
  "fwrite(z,'predicciones.csv',bom=T)"="fwrite(z,'recalibradas.csv',bom=T)",
  "fwrite(m,'calibracion.csv')"="fwrite(m,'calibracion.csv')"))

## 5. Modelo anual departamento y año (equivale a 07_modelamiento/principal.csv)
lineal <- function(y) {
  z <- d[is.finite(get(y)) & is.finite(presion)]
  z <- z[, if (.N>1) .SD, by=codigo]
  f <- lm(as.formula(paste(y,'~presion+factor(anio)+factor(codigo)')), data=z)
  G <- uniqueN(z$codigo); n <- nrow(z); K <- 1+uniqueN(z$anio)
  V <- vcovCL(f, cluster=z$codigo, type='HC0', cadjust=FALSE)['presion','presion']*G/(G-1)*(n-1)/(n-K)
  b <- unname(coef(f)['presion']); e <- sqrt(V)
  data.table(resultado=y, n=n, territorios=G, beta=b, li=b-qt(.975,G-1)*e, ls=b+qt(.975,G-1)*e)
}
ef <- rbindlist(lapply(k, lineal)); fwrite(ef, file.path(OUT,'principal.csv'), bom=TRUE)

## 6. Verificación contra las salidas originales --------------------------------
if (verificar) {
  cmp <- function(nombre, a, b) cat(sprintf('%-28s diferencia máxima %.2e\n', nombre, max(abs(a-b), na.rm=TRUE)))
  for (lado in names(prioridad)) cmp(paste('prioridad',lado), prioridad[[lado]]$puntaje, rd('08_multicriterio_nbi',paste0('prioridad_',lado,'.csv'))$puntaje)
  o <- rd('09_vulnerabilidad_validacion','puestos_y_resultados.csv')[variante %in% c('semanal','anual')]
  m <- merge(puestos, o[,.(codigo=as.integer(codigo),corte,variante,p0=puntaje,d0=deterioro)], by=c('codigo','corte','variante'))
  cmp('puntaje histórico', m$puntaje, m$p0); cat('deterioros distintos:', sum(m$deterioro!=m$d0, na.rm=TRUE), '\n')
  cmp('predicciones', fread(file.path(OUT,'predicciones.csv'))$probabilidad, rd('10_predictivo','predicciones.csv')$probabilidad)
  p0 <- rd('07_modelamiento','principal.csv')[1:3]
  cmp('efectos beta', ef$beta, p0$beta); cmp('efectos límite inferior', ef$li, p0$li); cmp('efectos límite superior', ef$ls, p0$ls)
  quit(save='no')
}
fwrite(log, file.path(OUT,'cambios_celdas.csv'), bom=TRUE)
fwrite(alerta, file.path(OUT,'exclusiones.csv'), bom=TRUE)
fwrite(fuente, file.path(OUT,'tb_fuente.csv'), bom=TRUE)
fwrite(estricto, file.path(OUT,'tb_estricto.csv'), bom=TRUE)
writeLines(enc2utf8(as.character(datos_txt)), file.path(OUT,'datos.json'), useBytes=TRUE)

## 7. Monitor -------------------------------------------------------------------
# Se parte siempre del base.RData previo a la integración; si no hay respaldo, se crea.
previo <- file.path(N,'respaldo','MonitorTB','base.RData')
if (!file.exists(previo)) { dir.create(dirname(previo), recursive=TRUE, showWarnings=FALSE); stopifnot(file.copy(file.path(UTB,'MonitorTB','base.RData'), previo)) }
env <- new.env(); load(previo, envir=env)
env$tb <- d[,.(codigo,anio,captacion,examen,contactos)]
env$r <- r
b <- fromJSON(datos_txt)$data; b$codigo <- as.integer(b$codigo); env$b <- b
env$x <- fread(file.path(OUT,'recalibradas.csv')); env$m <- fread(file.path(OUT,'calibracion.csv'))
env$u <- fread(file.path(OUT,'cupos.csv')); env$d <- fread(file.path(OUT,'beneficio.csv')); env$ef <- ef
env$mensual <- mensual[,.(codigo,anio,mes,atenciones=atenciones_15a,sri,examinados=sr_examinados,casos=casos_dx)]
extra <- fread(file.path(N,'departamento_tratamiento_contactos.csv'), encoding='UTF-8')
extra[, codigo := codigos$codigo[match(norm(departamento), codigos$clave)]]; env$extra <- extra
save(list=ls(env), envir=env, file=file.path(UTB,'MonitorTB','base.RData'), compress='gzip')

# Con el argumento "sin-panel" no se toca www/expertos.html.
if ('sin-panel' %in% commandArgs(TRUE)) { cat('Monitor actualizado (sin panel de expertos).\n'); quit(save='no') }
# Panel de expertos (equivale a 08_multicriterio_nbi/generar.cjs)
leer <- function(f) paste(readLines(f, encoding='UTF-8', warn=FALSE), collapse='\n')
html <- leer(file.path(DEV,'08_multicriterio_nbi','panel.html'))
html <- sub('/*DATA*/', as.character(datos_txt), html, fixed=TRUE)
html <- sub('/*ENGINE*/', leer(file.path(DEV,'08_multicriterio_nbi','motor.js')), html, fixed=TRUE)
html <- sub('Los datos de TB de 2025 tienen cierre pendiente.', 'Datos de TB del SIGTB obtenidos por acceso a información pública; 2025 es preliminar. Los contactos provienen de la base anterior.', html, fixed=TRUE)
writeLines(enc2utf8(html), file.path(UTB,'MonitorTB','www','expertos.html'), useBytes=TRUE)
cat('Monitor actualizado.\n')
