# Ejecutar desde MonitorTB. Sin conexión externa.
source("app.R")
key="ficticia"
ask=function(question,context)stop("Prueba local sin red")
stopifnot(!grepl("<script",normalize("<script>fallo()</script>")),grepl("<table>",normalize("| Uno | Dos |\n|---|---|\n|a|b|")))
testServer(server,{
 session$setInputs(depto="0",h="observado",indicador="captacion",k=5,tema="puntaje",vista="ranking")
 for(i in c("cuenta","ranking","lectura","cal","historico","cupos","trend","den","geo","decision","kpis","periodo"))stopifnot(!is.null(output[[i]]))
 for(j in 0:25)for(h in c("observado","previsto")){
  session$setInputs(depto=as.character(j),h=h)
  stopifnot(nzchar(lectura()),nzchar(tbText()),nzchar(denText()),!is.null(output$lectura))
 }
 session$setInputs(q="Prueba",enviar=1)
 stopifnot(!busy(),grepl("No se obtuvo",estado()))
 historia(list(list(q="Prueba",answer=normalize("| Año | Valor |\n|---|---|\n|2030|12|"))))
 session$flushReact()
 stopifnot(grepl("<table>",output$conversacion$html))
 session$setInputs(limpiar=1);stopifnot(length(historia())==0)
})
cat("Pruebas superadas\n")
