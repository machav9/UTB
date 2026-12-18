source("app.R")
key="ficticia"
mock=function(req)httr2::response(headers=list("Content-Type"="application/json"),body=charToRaw(jsonlite::toJSON(list(status="completed",output=list(list(content=list(list(text="| Año | Valor |\n|---|---|\n|2030|12|"))))),auto_unbox=TRUE)))
ask=function(question,context)httr2::request("https://prueba.invalid")
testServer(server,{
 session$setInputs(depto="0",h="observado",indicador="captacion",k=5,tema="puntaje",vista="chat")
 httr2::with_mocked_responses(mock,{
 session$setInputs(enviar=1,q="Tabla")
 for(i in 1:10)later::run_now(.05)
 session$flushReact()
 print(estado())
 stopifnot(!busy(),grepl("<table>",output$conversacion$html))
 })
})
