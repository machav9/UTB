historia=reactiveVal(list());busy=reactiveVal(FALSE);estado=reactiveVal(if(nzchar(key))"Conexión configurada" else "El administrador debe configurar OPENAI_API_KEY en el servidor.")
last=0;ticket=0
observeEvent(list(input$depto,input$h,input$limpiar),{
 ticket<<-ticket+1;historia(list());updateTextAreaInput(session,"q",value="")
 if(nzchar(key))estado("Conexión configurada")
})
output$estado=renderUI(div(role="status",if(busy())"Elaborando la respuesta…" else estado()))
output$conversacion=renderUI(tagList(lapply(historia(),function(a)div(class="msg",strong(a$q),div(class="scroll",HTML(a$answer))))))
observeEvent(input$enviar,{
 q=trimws(input$q)
 req(nzchar(key),!busy())
 if(!nzchar(q)||nchar(q)>1200)return(estado("Escriba una pregunta de hasta 1.200 caracteres."))
 if(as.numeric(Sys.time())-last<6)return(estado("Espere unos segundos antes de enviar otra pregunta."))
 last<<-as.numeric(Sys.time());id=ticket
 ctx=list(territorio=lugar(),periodo=period[[input$h]],tipo=input$h,lectura=lectura(),dengue=denText(),
 prioridad=rankdata()[,c(2:7,11:12,grep("^aporte ",names(r))),with=F],
 procesos_TB=filtro(tb),social=b[,c("departamento","nbi_valor","pobreza_2025","vivienda_valor","delgadez_2025")],
 cambios_conjuntos_por_duplicacion_de_uno_mas_incidencia=ef[,.(resultado,beta,li,ls)],
 validacion_nacional_2023_2025=m[evaluacion==0],cupos_por_anio=u[evaluacion==0],
 limites="TB 2025 provisional. Nutrición referencial. top5_pct es estabilidad en 5000 simulaciones. Nulos sin información. No se recomienda usar probabilidades recalibradas.",
 conversacion=tail(historia(),2))
 busy(TRUE)
 fail=function(e){
 busy(FALSE)
 if(id==ticket)estado(if(inherits(e,"httr2_http_401"))"El servidor debe revisar la clave." else if(inherits(e,"httr2_http_429"))"Se alcanzó el límite de uso. Intente más tarde." else "No se obtuvo respuesta. Revise conexión, modelo y cuota del servidor.")
 NULL
 }
 tryCatch({
 prom=httr2::req_perform_promise(ask(q,jsonlite::toJSON(ctx,auto_unbox=T,na="null",digits=4)))
 promises::catch(promises::then(prom,function(res){
 answer=extract(res)
 if(id==ticket && !session$isClosed())isolate({
 historia(tail(c(historia(),list(list(q=q,answer=answer))),6))
 updateTextAreaInput(session,"q",value="");estado("Respuesta generada con IA · Verifique las cifras.")
 })
 busy(FALSE);NULL
 }),fail)
 },error=fail)
})
