output$geo=renderLeaflet({
 g=geo;g$valor=if(input$tema=="puntaje")rankdata()$puntaje[match(g$codigo,rankdata()$codigo)] else b[[input$tema]][match(g$codigo,b$codigo)]
 pal=colorNumeric(c("#FFEAC1","#ECA129","#BD493B","#751229"),domain=c(0,100),na.color="#BBBCC3")
 g$texto=paste(b$departamento[match(g$codigo,b$codigo)],"·",fmt(g$valor))
 bb=sf::st_bbox(if(code())g[g$codigo==code(),] else g)
 leaflet(g,options=leafletOptions(preferCanvas=T,minZoom=4)) |> addTiles(urlTemplate="https://tile.openstreetmap.org/{z}/{x}/{y}.png",attribution='© <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>') |>
 addPolygons(layerId=~codigo,label=~texto,fillColor=~pal(valor),fillOpacity=.48,color=wine,weight=ifelse(g$codigo==code(),3,1),highlightOptions=highlightOptions(weight=3,bringToFront=TRUE)) |>
 addLegend(pal=pal,values=c(0,100,NA),title=if(input$tema=="puntaje")"Puntos" else "Porcentaje",na.label="Sin dato",position="bottomright") |>
 fitBounds(bb[[1]],bb[[2]],bb[[3]],bb[[4]])
})
observeEvent(input$geo_shape_click,updateSelectInput(session,"depto",selected=input$geo_shape_click$id))
observeEvent(input$pais,updateSelectInput(session,"depto",selected=0))
colors=c(Salud="#007568",Inundación="#185FC0","Movimiento en masa"="#A8480D")
output$cuenta=renderUI(tagList(lapply(names(colors),function(t)div(style=paste0("color:",colors[t]),"● ",t," · ",fmt(nrow(filtro(pts)[tipo==t]),0)))))
observe({
 req(input$vista=="mapa")
 input$tema;input$h;code()
 pm=leafletProxy("geo",session)
 for(t in names(colors)){
  pm=clearGroup(pm,t)
  if(t%in%input$capas){
   q=filtro(pts)[tipo==t]
   if(nrow(q))pm=addCircleMarkers(pm,lng=q$lon,lat=q$lat,radius=6,color="white",weight=1,fillColor=colors[t],fillOpacity=.92,group=t,popup=as.character(htmltools::htmlEscape(paste(t,q$nombre,sep=" · "))),clusterOptions=markerClusterOptions(chunkedLoading=T,maxClusterRadius=40,iconCreateFunction=htmlwidgets::JS(sprintf("function(c){return L.divIcon({className:'grupo',html:'<b style=\"background:%s\">'+c.getChildCount()+'</b>',iconSize:[40,40]})}",colors[t]))))
  }
 }
})
sumOk=function(y)if(all(is.na(y)))NA_real_ else sum(y,na.rm=T)
denText=reactive({
 z=filtro(rankdata())
 if(!code())return(paste("Perú tiene datos de cuatro semanas para",sum(!is.na(z$casos_4s)),"territorios en esta ventana. Las líneas suman solo los datos disponibles cada semana. La cobertura cambia y puede explicar parte de las diferencias."))
 o=localb()$observado_4s;f=localb()$previsto_4s
 paste(lugar(),"· Observado en noviembre de 2026 (4 semanas):",fmt(o,0),". Pronóstico del 20 dic al 16 ene:",fmt(f,0),".",if(is.na(f))"No hay modelo para este territorio." else if(is.na(o))"No hay ventana observada completa." else paste("Diferencia prevista de",fmt(f-o,0),"casos respecto de noviembre."))
})
output$denText=renderUI(note(denText()))
output$den=renderPlot({
 obs=filtro(s)[,.(valor=sumOk(casos),serie="Observado"),by=inicio]
 pre=filtro(p)[,.(valor=sumOk(previstos),serie="Pronóstico"),by=inicio]
 z=rbind(obs,pre);z$inicio=as.Date(z$inicio)
 validate(need(any(is.finite(z$valor)),"No hay semanas con registros para este territorio."))
 graph=ggplot(z,aes(inicio,valor,color=serie))+geom_line(linewidth=1,na.rm=T)+geom_point(size=1.4,na.rm=T)+scale_color_manual(values=c(Observado=wine,Pronóstico=blue))+scale_x_date(date_breaks="3 months",labels=function(v)paste(c("ene","feb","mar","abr","may","jun","jul","ago","sep","oct","nov","dic")[as.integer(format(v,"%m"))],format(v,"%y")))+labs(x=NULL,y="Casos por semana")+classic
 if(code() && any(is.finite(pre$valor)))graph=graph+geom_ribbon(data=filtro(p),aes(x=as.Date(inicio),ymin=inferior,ymax=superior),inherit.aes=F,fill=blue,alpha=.15,na.rm=T)
 graph
})
output$denPie=renderUI(p("Confirmados y probables hasta la semana 47 de 2026. La serie prevista comienza el 29 de noviembre y llega a marzo de 2027. Solo hay pronósticos para 19 departamentos con historia modelable. La banda departamental muestra los límites provistos por el modelo."))
serie=reactive(filtro(tb)[,.(valor=median(get(input$indicador),na.rm=T),n=sum(is.finite(get(input$indicador)))),by=anio][order(anio)])
tbText=reactive({
 a=serie()[anio>=2024]
 paste(if(!code())"Mediana departamental sin ponderar" else lugar(),"· 2024",fmt(a$valor[1],2),"· 2025",fmt(a$valor[2],2),".",if(anyNA(a$valor))"La falta de datos impide comparar estos años." else paste("Cambio de",fmt(diff(a$valor),2),if(input$indicador=="captacion")"por 100 atenciones." else "puntos porcentuales."),if(!code())paste("Cobertura de",a$n[1],"y",a$n[2],"territorios."))
})
output$tbText=renderUI(note(tbText()))
output$trend=renderPlot({
 validate(need(any(is.finite(serie()$valor)),"Indicador sin datos verificables."))
 ggplot(serie(),aes(anio,valor))+geom_line(color=wine,linewidth=1,na.rm=T)+geom_point(color=wine,size=3,na.rm=T)+scale_x_continuous(breaks=2018:2025)+labs(x=NULL,y=if(input$indicador=="captacion")"Por 100 atenciones" else "Porcentaje")+classic
})
output$mensual=renderPlot({
 z=filtro(mensual)[,.(atenciones=sum(atenciones),sri=sum(sri),casos=sum(casos)),by=.(anio,mes)]
 z[,fecha:=as.Date(sprintf("%d-%02d-01",anio,mes))]
 z[,valor:=if(input$serie_m=="captacion")100*sri/atenciones else if(input$serie_m=="casos")casos else sri]
 if(input$serie_m!="casos")z=z[anio<=2025]
 ggplot(z[is.finite(valor)],aes(fecha,valor))+geom_line(color=wine,linewidth=.9)+scale_x_date(date_breaks="1 year",date_labels="%Y")+labs(x=NULL,y=NULL)+classic
})
output$mensual_nota=renderUI(tagList(p("Atenciones en mayores de 15 años y sintomáticos hasta diciembre de 2025; casos hasta junio de 2026, preliminares."),
 note("Un modelo mensual departamental (2018–2019 y 2023–2025) no encontró asociación entre dengue y sintomáticos identificados: al duplicar el dengue, +0,1 % (IC 95 %: −4,6 a +5,0). No descarta efectos en establecimientos o distritos."),
 if(code()==22)note("San Martín: los establecimientos que reportan sintomáticos pasaron de 334 (2019) a 62 (2025). Verificar el subregistro antes de interpretar la caída.")))
output$extra=renderUI({
 z=if(code()==0)extra[order(departamento)] else extra[codigo==code()]
 tagList(div(class="scroll",tbl(data.frame(Departamento=z$departamento,"Éxito de tratamiento 2024 (%)"=fmt(z$pct_exito),"Pérdida en seguimiento 2024 (%)"=fmt(z$pct_perdida),"Fallecidos 2024 (%)"=fmt(z$pct_fallecido),"Contactos por caso"=fmt(z$contactos_por_caso,2),"Contactos examinados (%)"=fmt(z$pct_contactos_examinados),check.names=F))),
 p("Tratamiento: cohorte 2024, TB sensible. Contactos: acumulado 2018 a junio de 2026, sin desagregar por año. No entran en el puntaje."))
})
effects=tbl(data.frame(Proceso=c("Captación","Examen de sintomáticos","Examen de contactos"),Cambio=fmt(ef$beta,3),"Intervalo del 95 %"=paste(fmt(ef$li,3),"a",fmt(ef$ls,3)),check.names=F))
output$efectos=renderUI(tagList(p("Modelo conjunto de 2018 a 2025 con efectos fijos de territorio y año. Cambio estimado al duplicar uno más la incidencia anual de dengue, en las unidades de cada indicador."),effects,note("Los tres intervalos incluyen cero. No se identificó una reducción concluyente ni un umbral causal. Estos resultados conjuntos no estiman el efecto de un departamento individual.")))
output$historico=renderUI({
 if(code()){
 z=filtro(x);if(!nrow(z))return(p("Sin predicciones evaluables para ",lugar()))
 tbl(data.frame(Año=z$evaluacion,Inicial=fmt(z$probabilidad,3),Recalibrada=fmt(z$ajustada,3),Deterioro=ifelse(is.na(z$evento),"Sin verificar",ifelse(z$evento==1,"Sí","No"))))
 }else p(paste(sum(!is.na(x$evento)),"de",nrow(x),"predicciones verificadas. Ocurrieron",sum(x$evento,na.rm=T),"deterioros. Seleccione un departamento para ver su historial."))
})
output$cupos=renderUI({
 a=u[evaluacion==0 & cupos==as.numeric(input$k)]
 tagList(tbl(data.frame(Estrategia=a$metodo,Verificados=a$verificados,Aciertos=a$aciertos,"Falsas alertas"=a$falsas,Omitidos=a$omitidos,"Precisión (%)"=fmt(a$vpp*100),"Sensibilidad (%)"=fmt(a$sensibilidad*100),check.names=F)),p("Total de tres años. Se eligieron los puestos antes de excluir resultados sin verificar. La recalibración mantiene el orden del modelo de procesos. La matriz histórica usa dengue anual."))
})
output$cal=renderUI(tagList(tbl(data.frame(Año=ifelse(m$evaluacion==0,"Conjunto",m$evaluacion),Observado=fmt(m$observada,3),Inicial=fmt(m$original,3),Recalibrado=fmt(m$ajustada,3),"Brier inicial"=fmt(m$brier_inicial,3),"Brier final"=fmt(m$brier_final,3),check.names=F)),note(paste("Cada intercepto se ajustó con predicciones verificadas de años anteriores desde 2022. El error de Brier pasó de",fmt(m[evaluacion==0]$brier_inicial,3),"a",fmt(m[evaluacion==0]$brier_final,3),"y la probabilidad recalibrada media fue",fmt(m[evaluacion==0]$ajustada,3),"frente a",fmt(m[evaluacion==0]$observada,3),"observado. Mantener el modelo como experimental."))))
output$decision=renderPlot({
 z=melt(d[evaluacion==0, .(umbral,inicial,recalibrado,todos,ninguno=as.numeric(ninguno))],id.vars="umbral",measure.vars=c("inicial","recalibrado","todos","ninguno"))
 ggplot(z,aes(umbral*100,value,color=variable))+geom_line(linewidth=1)+scale_color_manual(values=c(wine,blue,gold,"grey40"),labels=c("Inicial","Recalibrado","Todos","Ninguno"))+labs(x="Umbral de decisión (%)",y="Beneficio neto")+classic+guides(color=guide_legend(nrow=2))
})
output$fuentes=renderUI(tagList(p("Atenciones, sintomáticos respiratorios y casos de TB provienen del SIGTB (acceso a información pública, 2025 preliminar); los contactos, de la base anterior."),
 p("El corte es fijo. La prioridad observada utiliza dengue de las semanas 44–47 de 2026 y la prospectiva usa las semanas 51–52 de 2026 y 1–2 de 2027. Las tasas de TB usan la población de 2025; las de dengue y personal, la de 2026 (proyecciones por distrito sumadas por departamento, no el Censo 2025). La población de Tumbes está pendiente de validar."),
 tbl(data.frame(Dimensión=c("Presión de dengue","Carga de TB","Desempeño de TB","Capacidad sanitaria","Vulnerabilidad social","Nutrición","Exposición ambiental"),"Peso (%)"=c(25,15,20,15,10,5,10),Fuente=c("Dengue observado o modelado","Casos nuevos 2025","Tres procesos de TB 2025","Personal del primer nivel 2026","Pobreza y necesidades básicas insatisfechas 2025","Delgadez 2025, referencial","CENEPRED 2023, población clasificada"),check.names=F)),
 p("Se combinan percentiles orientados a mayor vulnerabilidad. La estabilidad indica cuántas veces se conserva un lugar entre los cinco primeros al variar los pesos en 5.000 simulaciones. No es una probabilidad de deterioro."),
 p("De 33.779 registros de establecimientos, 13.322 carecen de coordenadas y seis no se asociaron a un distrito único. El mapa muestra 20.451 ubicaciones del registro, sin confirmar servicios TB activos. Se excluyeron tres puntos críticos sin distrito único. Los límites departamentales están simplificados.")))
