suppressPackageStartupMessages({library(data.table);library(jsonlite);library(commonmark)})
S <- commandArgs(TRUE)[1]; P <- 'C:/Users/mario/OneDrive/Documentos/Diplomado/Capstone/UTB'
N <- file.path(P,'TB_FINAL/UTB/desarrollo_utb/12_sigtb'); O <- file.path(P,'Entregables_HTML'); dir.create(O, showWarnings=FALSE)
leer <- function(f) paste(readLines(f, encoding='UTF-8', warn=FALSE), collapse='\n')
escribir <- function(x,f) writeLines(enc2utf8(x), file.path(O,f), useBytes=TRUE)
norm <- function(x) toupper(iconv(x,'UTF-8','ASCII//TRANSLIT'))
datos <- fromJSON(file.path(N,'salidas/datos.json'), simplifyVector=FALSE)

# Presentación con mapas vectoriales
color <- function(v) if (is.na(v)) '#bbbcc3' else if (v>=65) '#751229' else if (v>=55) '#bd493b' else if (v>=45) '#eca129' else if (v>=30) '#f6c977' else '#ffeac1'
mapa <- function(lado) {
  a <- fread(file.path(N,'salidas',paste0('prioridad_',lado,'.csv')), encoding='UTF-8')
  paste0('<svg viewBox="0 0 280 380">', paste(sapply(seq_len(nrow(a)), function(i) sprintf('<path d="%s" fill="%s" stroke="#8c1d2c" stroke-width=".4"/>', datos$geo[[sprintf('%02d',a$codigo[i])]], color(a$puntaje[i]))), collapse=''), '</svg>')
}
h <- leer(file.path(S,'h_deck.html'))
h <- sub('{{MAP_OBS}}', mapa('observado'), h, fixed=TRUE); h <- sub('{{MAP_PRE}}', mapa('previsto'), h, fixed=TRUE)
escribir(h,'Presentacion_DPCTB.html')

# Prototipo
m <- fread(file.path(N,'departamento_mes.csv'), encoding='UTF-8')[order(departamento,anio,mes)]
mensual <- lapply(split(m, norm(m$departamento)), function(z) lapply(seq_len(nrow(z)), function(i) list(z$atenciones_15a[i], z$sri[i], z$casos_dx[i])))
e <- fread(file.path(N,'departamento_tratamiento_contactos.csv'), encoding='UTF-8')
extra <- setNames(lapply(seq_len(nrow(e)), function(i) list(exito=e$pct_exito[i], perdida=e$pct_perdida[i])), norm(e$departamento))
D <- toJSON(list(data=datos$data, geo=datos$geo, mensual=mensual, extra=extra, efecto=fread(file.path(N,'salidas/principal.csv'), encoding='UTF-8')), auto_unbox=TRUE, na='null', null='null', digits=NA)
h <- leer(file.path(S,'h_proto.html'))
M <- file.path(S,'meto'); WB <- file.path(O,'web')
for (z in c('METO_HTML','METO_JS','METO_CSS','METO_BAR')) h <- sub(paste0('{{',z,'}}'), leer(file.path(M, c(METO_HTML='h_meto.html',METO_JS='h_meto.js',METO_CSS='h_meto.css',METO_BAR='h_mbar.html')[[z]])), h, fixed=TRUE)
h <- sub('{{EXTRA}}', paste(readLines(file.path(WB,'monitor.json'), encoding='UTF-8', warn=FALSE), collapse=''), h, fixed=TRUE)
h <- sub('{{BASE}}', paste(readLines(file.path(WB,'base.json'), encoding='UTF-8', warn=FALSE), collapse=''), h, fixed=TRUE)
h <- sub('{{DIST}}', paste(readLines(file.path(WB,'distritos.json'), encoding='UTF-8', warn=FALSE), collapse=''), h, fixed=TRUE)
h <- sub('{{INDICES}}', paste(readLines(file.path(WB,'indices.json'), encoding='UTF-8', warn=FALSE), collapse=''), h, fixed=TRUE)
h <- sub('{{PUNTOS}}', paste(readLines(file.path(WB,'puntos.json'), encoding='UTF-8', warn=FALSE), collapse=''), h, fixed=TRUE)
h <- sub('{{ENGINE}}', leer(file.path(P,'TB_FINAL/UTB/desarrollo_utb/08_multicriterio_nbi/motor.js')), h, fixed=TRUE)
h <- sub('{{DATA}}', as.character(D), h, fixed=TRUE)
v <- leer(file.path(P,'TB_FINAL/UTB/MonitorTB/www/validacion.html'))
v <- gsub('<style>.*?</style>','',v,perl=TRUE); v <- gsub('<small>UTB / VALIDACI.*?</small>','',v,perl=TRUE); v <- sub('<h1>.*?</h1>','',v,perl=TRUE)
v <- gsub('<h2>','<h3>',gsub('</h2>','</h3>',v,fixed=TRUE),fixed=TRUE); v <- gsub('class="call"','class="note"',v,fixed=TRUE); v <- sub('<p><small>Atenciones.*?</small></p>','',v,perl=TRUE); v <- sub('</html>','',v,fixed=TRUE)
h <- sub('{{VALIDACION}}', v, h, fixed=TRUE)
escribir(h,'Prototipo_TB.html')

# Documentos
estilo <- '<style>body{font:16px/1.55 Calibri,Segoe UI,sans-serif;color:#23222a;max-width:900px;margin:auto;padding:28px}h1,h2,h3{font-family:Cambria,Georgia,serif;color:#8c1d2c;line-height:1.2}h2{border-bottom:2px solid #e8a317;padding-bottom:4px;margin-top:32px}table{width:100%;border-collapse:collapse;font-size:14px;display:block;overflow:auto}th{background:#8c1d2c;color:#fff}th,td{padding:7px 10px;border-bottom:1px solid #e4e1e6;text-align:left}tr:nth-child(even) td{background:#f4f2f3}code{background:#f4f2f3;padding:1px 4px;border-radius:4px}blockquote{background:#fdf2da;border-left:5px solid #e8a317;margin:16px 0;padding:6px 16px}a{color:#8c1d2c}</style>'
doc <- function(md,titulo,salida) escribir(paste0('<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>',titulo,'</title>',estilo,markdown_html(md, extensions=TRUE),'</html>'), salida)
doc(leer(file.path(S,'h_guia.md')), 'Guía de la herramienta · DPCTB', 'Guia_herramienta_DPCTB.html')
a <- leer(file.path(P,'Analisis_SIGTB_SAIP.md'))
i <- regexpr('## 6. ', a, fixed=TRUE); j <- regexpr('## 7. ', a, fixed=TRUE); stopifnot(i>0, j>i)
nuevo <- paste0('## 6. Matriz de TB_FINAL con datos del SIGTB\n\n| Puesto | Observada (17 de 25) | Prospectiva (16 de 25) |\n|---|---|---|\n| 1 | Loreto 68,0 | Ucayali 73,9 |\n| 2 | La Libertad 66,5 | Loreto 70,0 |\n| 3 | Lambayeque 65,7 | Tumbes 64,9 |\n| 4 | Ucayali 65,2 | La Libertad 58,7 |\n| 5 | Tumbes 61,7 | Piura 54,8 |\n\nValidación 2022-2025: AUC 0,70 (índice de procesos) y 0,66 (matriz), 77 predicciones verificadas. Tasas con población por distrito 2025 (TB) y 2026 (dengue y personal); la de Tumbes está pendiente de validar. Los contactos anuales provienen de la base anterior.\n\n',
  '**Pendiente de pedir a la DPCTB:** detección mensual 2026 y cierre de 2025; detección 2016-2017; contactos con fecha y enlace con el caso; explicación de San Martín; definición del cambio de indicador de SR positivos; actualización periódica.\n\n')
a <- paste0(substr(a,1,i-1), nuevo, substring(a,j))
doc(a, 'Análisis con datos del SIGTB', 'Analisis_SIGTB.html')
cat('ok\n')
