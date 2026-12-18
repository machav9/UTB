# Genera web/index.html (versión para publicar) desde Prototipo_TB.html: sin imprimir, descargar ni hash; datos en archivos aparte
P <- 'C:/Users/mario/OneDrive/Documentos/Diplomado/Capstone/UTB/Entregables_HTML'
leer <- function(f) readLines(file.path(P,f), encoding='UTF-8', warn=FALSE)
x <- leer('Prototipo_TB.html'); w <- leer('web/index.html')
uno <- function(v, ini) { i <- which(startsWith(v, ini)); stopifnot(length(i)==1); i }
poner <- function(ini, n=1, por) { i <- uno(x, ini); x <<- append(x[-(i:(i+n-1))], por, i-1) }
dewweb <- function(ini, n=1) w[uno(w, ini):(uno(w, ini)+n-1)]
meta <- '<meta name="claude:search" content="Herramienta de priorización sobre la continuidad de la atención de tuberculosis ante el dengue en los departamentos del Perú. Tiene una versión simplificada (ranking, mapa, ficha, serie mensual) y una metodológica con pestañas: prioridad, expertos, mapa con capas, dengue semanal, tuberculosis, validación, chat y fuentes. Incluye una ventana para que expertos ponderen los criterios con matrices de Saaty y un asistente de preguntas.">'
x <- append(x, meta, grep('<meta name="theme-color"', x))
poner('let X=', 1, 'let X=null,PTS=null;')
poner('let BASE=', 1, 'let BASE=null,BP=null;')
poner('let ZX=', 1, 'let ZX=null;')
poner('let DIS=', 1, 'let DIS=null,DP=null,ds={dep:"0",ind:"tbr",sel:-1},dv=null;')
poner(' <div class="seg s"><button id="undo"', 1, sub('<button id="share">Copiar enlace</button>','', x[uno(x,' <div class="seg s"><button id="undo"')], fixed=TRUE))
poner('  <div class="acts"><button id="csv">', 1, dewweb('  <div class="acts"><button id="copy">'))
poner(' history.replaceState', 1, '')
poner("$('print').onclick", 1, '')
poner("$('share').onclick", 4, dewweb("$('copy').onclick"))
i <- uno(x,'readHash();'); j <- uno(x,'sliders();efecto();iniciarAhp();')
guardado <- x[uno(x,"try{const g=JSON.parse(localStorage")]
x <- c(x[1:(i-1)],
  '{const best=evaluate(data,{...standard,w:st.w},st.side).rows.find(z=>z.rank);if(best)st.sel=best.r.codigo}',
  guardado,
  'window.claude?.hot?.snapshot(()=>({st,mine,alias}));',
  "const boot=s=>{if(s&&s.st)({st,mine,alias}=s);sliders();efecto();iniciarAhp();iniciarMeto();iniciarChat();$('ms').onclick=()=>setMode('s');$('mm').onclick=()=>setMode('m');document.body.dataset.mode='s';render();xlista()};",
  'window.claude?.hot?.ready?window.claude.hot.ready(boot):boot(window.claude?.hot?.data);',
  "fetch('monitor.json').then(r=>r.json()).then(j=>{X=j;xlista()}).catch(()=>{});",
  "fetch('base.json').then(r=>r.json()).then(j=>{BASE=j;xlista()}).catch(()=>{});",
  "fetch('distritos.json').then(r=>r.json()).then(j=>{DIS=j;xlista()}).catch(()=>{});",
  "fetch('indices.json').then(r=>r.json()).then(j=>{ZX=j;xlista()}).catch(()=>{});",
  "fetch('puntos.json').then(r=>r.json()).then(j=>{PTS=j;xlista()}).catch(()=>{});",
  x[(j+1):length(x)])
writeLines(enc2utf8(x), file.path(P,'web/index.html'), useBytes=TRUE)
cat('ok\n')
