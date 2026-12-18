key=Sys.getenv("OPENAI_API_KEY")
model=Sys.getenv("UTB_MODEL","gpt-4.1-mini")
normalize=function(txt){
 txt=stringi::stri_trans_nfc(enc2utf8(paste(txt,collapse="\n")))
 txt=gsub("\r\n?","\n",txt)
 txt=gsub("[\u200b\ufeff]","",txt)
 txt=gsub("(^```(markdown|md)?[[:space:]]*\n|\n```[[:space:]]*$)","",trimws(txt))
 # No se admiten enlaces, imágenes ni HTML del modelo.
 txt=gsub("\\[","［",txt)
 txt=as.character(htmltools::htmlEscape(txt))
 commonmark::markdown_html(txt,extensions="table",normalize=TRUE)
}
ask=function(question,context){
 httr2::request("https://api.openai.com/v1/responses") |>
 httr2::req_auth_bearer_token(key) |>
 httr2::req_body_json(list(model=model,store=FALSE,max_output_tokens=950,
 instructions=paste("Eres analista de vigilancia departamental en Perú. Responde en español claro solo sobre TB, dengue y continuidad operativa con los datos agregados enviados. No inventes cifras ni extrapoles territorios faltantes. Distingue observación, pronóstico y simulación. Cita periodo, universo y límites. Sin inferencia causal, diagnósticos ni datos personales. El puntaje es prioridad relativa, no probabilidad. Si falta información, dilo. Usa Markdown breve, títulos en negrita, tablas con encabezado y separadores, sin HTML, enlaces ni bloques de código. Traduce nombres internos y usa coma decimal."),
 input=paste("Datos del monitor",context,"Pregunta",question,sep="\n"))) |>
 httr2::req_timeout(45)
}
extract=function(res){
 body=httr2::resp_body_json(res)
 stopifnot(body$status=="completed")
 out=unlist(lapply(body$output,function(item)lapply(item$content,function(part)part$text)))
 stopifnot(length(out)>0)
 normalize(out)
}
