library(shiny)
library(leaflet)
library(data.table)
library(ggplot2)
library(promises)
source("chat.R",local=TRUE)
load("base.RData")
wine="#8C1D2C";gold="#BE7600";blue="#176A81"
fmt=function(z,k=1)ifelse(is.na(z),"Sin dato",formatC(z,digits=k,format="f",big.mark=".",decimal.mark=","))
dep=c("Perú"=0,setNames(b$codigo,b$departamento))
namesTB=c("Captación de sintomáticos por 100 atenciones"="captacion","Sintomáticos examinados (%)"="examen","Contactos examinados (%)"="contactos")
period=c(observado="1–28 nov 2026",previsto="20 dic 2026 – 16 ene 2027")
classic=theme_classic(base_size=14)+theme(legend.position="bottom",legend.title=element_blank(),axis.title=element_text(size=11),plot.margin=margin(12,16,12,8))
card=function(...)div(class="boxcard",...)
note=function(...)div(class="note",...)
metric=function(label,value,detail)div(class="metric",tags$small(label),strong(value),span(detail))
tbl=function(z)div(class="scroll",tags$table(tags$thead(tags$tr(lapply(names(z),tags$th))),tags$tbody(lapply(seq_len(nrow(z)),function(i)tags$tr(lapply(z,function(col)tags$td(as.character(col[i]))))))))
tab=function(title,id,ic,...)tabPanel(tagList(icon(ic),title),...,value=id)
ui=fluidPage(lang="es",title="Continuidad TB · Perú",
 tags$head(tags$link(rel="stylesheet",href="estilo.css"),tags$meta(name="viewport",content="width=device-width, initial-scale=1")),
 tags$header(h1(icon("heart-pulse")," Monitor de continuidad TB"),span("PERÚ   /   DENGUE Y TUBERCULOSIS"),strong("Corte · dic 2026")),
 div(class="filtros",selectInput("depto","Territorio",dep,selectize=FALSE),radioButtons("h","Prioridad",c("Observada"="observado","Prospectiva"="previsto"),inline=T),uiOutput("periodo"),actionButton("reset","Restablecer",icon=icon("rotate-left"))),
 tabsetPanel(id="vista",
 tab("Prioridad","ranking","ranking-star",
 uiOutput("kpis"),div(class="cols",card(h2("¿Dónde priorizar?"),p("Puntos sobre 100. Un valor mayor indica mayor prioridad relativa dentro del grupo evaluable."),uiOutput("ranking")),
 div(uiOutput("lectura"),card(h3("Pesos y simulaciones"),p("Explore la matriz ampliada, modifique los pesos por experto y ejecute simulaciones en una ventana independiente. El monitor conserva los pesos base."),
 tags$a(class="btn btn-default",href="expertos.html",target="_blank",rel="noopener","Abrir panel de expertos ↗"),br(),br(),downloadButton("csv","Descargar prioridad"))))),
 tab("Mapa","mapa","map",
 div(class="mapgrid",card(h2("Capas del mapa"),selectInput("tema","Color departamental",c("Prioridad"="puntaje","Hogares con NBI (%)"="nbi_valor","Población clasificada expuesta a inundación (%)"="inundacion_pct_solo_clasificados_2023","Población clasificada expuesta a movimientos en masa (%)"="movimientos_pct_solo_clasificados_2023"),selectize=F),
 checkboxGroupInput("capas","Ubicaciones",c("Establecimientos de salud"="Salud","Zonas críticas de inundación"="Inundación","Zonas críticas de movimiento en masa"="Movimiento en masa")),uiOutput("cuenta"),p("Seleccione un departamento en el mapa. Amplíe los grupos para ver cada punto y pulse sobre él para leer el detalle."),actionButton("pais","Ver Perú"),p("CENEPRED 2023 · Escenarios de exposición. Los puntos no delimitan áreas inundadas. Las calles requieren internet.")),
 div(class="mapframe",leafletOutput("geo",height="68vh")))),
 tab("Dengue","dengue","mosquito",card(h2("Dengue por semana epidemiológica"),uiOutput("denText"),plotOutput("den",height="350px"),uiOutput("denPie"))),
 tab("Tuberculosis","tb","lungs",card(h2("Continuidad de las actividades de TB"),selectInput("indicador","Indicador anual",namesTB,selectize=F,width="100%"),uiOutput("tbText"),plotOutput("trend",height="325px"),p("SIGTB obtenido por acceso a información pública, 2018 a 2025; 2025 es preliminar. Contactos: base anterior. Los espacios en la serie indican datos ausentes o en revisión.")),
 card(h2("Serie mensual del SIGTB"),selectInput("serie_m","Indicador mensual",c("Sintomáticos respiratorios identificados"="sri","Captación por 100 atenciones"="captacion","Casos de TB por mes de diagnóstico"="casos"),selectize=F,width="100%"),plotOutput("mensual",height="300px"),uiOutput("mensual_nota")),
 card(h2("Tratamiento y contactos"),uiOutput("extra")),
 card(h2("¿Hay evidencia de desplazamiento?"),uiOutput("efectos"))),
 tab("Validación","validacion","chart-line",card(h2("¿Qué utilidad tuvo anticipar el deterioro?"),note("Evaluación retrospectiva nacional · 2023–2025. El evento es una caída de al menos dos de los tres procesos de TB al año siguiente. Esta pestaña no emite alertas actuales."),uiOutput("historico"),radioButtons("k","Departamentos seleccionados por año",c(3,5,10),selected=5,inline=T),uiOutput("cupos")),
 card(h2("Recalibración y beneficio neto"),uiOutput("cal"),plotOutput("decision",height="310px"),p("El umbral representa el riesgo mínimo que justificaría actuar. El beneficio descuenta las falsas alertas según ese umbral. Se comparan decisiones hipotéticas, sin estimar costos reales ni beneficios clínicos."))),
 tab("Chat epidemiológico","chat","comments",card(h2("Consultar los resultados"),note("El asistente usa el territorio y la prioridad seleccionados. Envía la consulta y los indicadores agregados a OpenAI. Evite nombres de pacientes, identificadores y claves. Verifique las respuestas antes de tomar decisiones."),
 uiOutput("conversacion"),textAreaInput("q","Pregunta",placeholder="¿Qué factores explican la posición de este departamento?",width="100%",rows=3),actionButton("enviar","Consultar",icon=icon("paper-plane")),actionButton("limpiar","Nueva conversación"),uiOutput("estado"))),
 tab("Fuentes","fuentes","circle-info",card(h2("Cómo leer el monitor"),uiOutput("fuentes"),tags$a(href="validacion.html",target="_blank","Consultar el desarrollo del modelo predictivo ↗")))))
server=function(input,output,session){
 code=reactive(as.integer(req(input$depto)))
 lugar=reactive(names(dep)[dep==code()])
 filtro=function(dat)if(code()==0)dat else dat[codigo==code()]
 rankdata=reactive(r[horizonte==input$h])
 localb=reactive(b[b$codigo==code(),])
 observeEvent(input$reset,{updateSelectInput(session,"depto",selected=0);updateRadioButtons(session,"h",selected="observado");updateCheckboxGroupInput(session,"capas",selected=character());updateSelectInput(session,"tema",selected="puntaje");updateSelectInput(session,"indicador",selected="captacion");updateTabsetPanel(session,"vista",selected="ranking")})
 output$periodo=renderUI(div(tags$small("Ventana de dengue"),br(),strong(period[[input$h]])))
 output$kpis=renderUI({
 a=rankdata();f=filtro(a);n=sum(!is.na(a$puesto))
 div(class="metrics",metric("Departamentos evaluables",paste(n,"de 25"),"Con matriz completa"),metric(if(code()==0)"Primera prioridad" else lugar(),if(code()==0)a$departamento[1] else if(is.na(f$puesto))"Sin puesto" else paste("Puesto",f$puesto),if(code()==0)paste(fmt(a$puntaje[1]),"puntos") else if(is.na(f$puntaje))"Datos insuficientes" else paste(fmt(f$puntaje),"puntos")),
 metric("Casos de dengue · 4 semanas",if(all(is.na(f$casos_4s)))"Sin dato" else fmt(sum(f$casos_4s,na.rm=T),0),if(!code())paste("Suma parcial de",sum(!is.na(f$casos_4s)),"territorios") else period[[input$h]]),
 metric("Entre los cinco primeros",if(!code())paste(sum(a$top5_pct>=80,na.rm=T),"estables") else if(is.na(f$top5_pct))"Sin dato" else paste0(fmt(f$top5_pct),"%"),if(!code())"En ≥ 80 % de las simulaciones" else "En 5.000 simulaciones"))
 })
 output$ranking=renderUI({
 a=rankdata()
 tagList(lapply(seq_len(nrow(a)),function(i){
 z=a[i];ok=!is.na(z$puesto)
 tags$button(class=paste("fila",if(z$codigo==code())"elegida"),onclick=sprintf("Shiny.setInputValue('elegir',%d,{priority:'event'})",z$codigo),
 span(if(ok)z$puesto else "–"),strong(z$departamento),div(class="rail",if(ok)div(style=paste0("width:",round(z$puntaje,2),"%;background:",if(i<6)wine else "#C68615"))),span(if(ok)fmt(z$puntaje) else "S/D"))
 }))
 })
 observeEvent(input$elegir,updateSelectInput(session,"depto",selected=input$elegir))
 lectura=reactive({
 a=rankdata();z=filtro(a)
 if(!code())return(paste("En",period[[input$h]],"las tres primeras prioridades son",paste(a$departamento[1:3],collapse=", "),".",sum(is.na(a$puesto)),"territorios quedan sin puesto. La falta de datos no implica riesgo bajo."))
 if(is.na(z$puesto))return(paste(lugar(),"no tiene posición calculable. Revise la disponibilidad de",gsub("SR","sintomáticos respiratorios",z$motivo_sin_puntaje),"."))
 aportes=unlist(z[,grep("^aporte ",names(z)),with=F])
 paste(lugar(),"ocupa el puesto",z$puesto,"de",sum(!is.na(a$puesto)),"territorios. Los mayores aportes corresponden a",paste(sub("aporte ","",names(sort(aportes,decreasing=T))[1:2]),collapse=" y "),". En el 90 % central de las simulaciones su puesto va de",z$p05_puesto,"a",z$p95_puesto,".")
 })
 output$lectura=renderUI(card(h2(lugar()),note(lectura()),if(code()){
 z=localb();tbl(data.frame(Indicador=c("Pobreza monetaria","Hogares con NBI","Carencias de vivienda","Delgadez referencial"),Porcentaje=fmt(c(z$pobreza_2025,z$nbi_valor,z$vivienda_valor,z$delgadez_2025))))
 }else p("Seleccione una fila para conocer sus determinantes. S/D indica que faltan datos."),p("Los grupos evaluables cambian entre horizontes. Evite comparar directamente los puestos.")))
 output$csv=downloadHandler(function()paste0("prioridad-",input$h,".csv"),function(file){a=rankdata();fwrite(a[,.(Departamento=departamento,Puesto=puesto,Puntos=puntaje,'Porcentaje entre cinco primeros'=top5_pct,'Casos en cuatro semanas'=casos_4s,'Información faltante'=motivo_sin_puntaje)],file,bom=T)})
 source("vistas.R",local=T)
 source("asistente.R",local=T)
}
shinyApp(ui,server)
