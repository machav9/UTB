# Ejecutar en una sesión interactiva de RStudio desde cualquier directorio.
# Solo para equipos donde la variable aún no está configurada.
local({
 if (nzchar(Sys.getenv("OPENAI_API_KEY"))) {
   message("Ya existe una clave en este entorno. No se modificó.")
 } else {
   stopifnot(interactive(),requireNamespace("askpass",quietly=TRUE))
   file=path.expand("~/.Renviron")
   old=if(file.exists(file))readLines(file,warn=FALSE) else character()
   if(any(grepl("^\\s*OPENAI_API_KEY\\s*=",old)))stop("Ya existe una entrada. Revise ~/.Renviron y reinicie R.")
   secret=askpass::askpass("Clave de OpenAI para el monitor local")
   if(length(secret)!=1 || !grepl("^[A-Za-z0-9_-]{20,}$",secret))stop("Entrada cancelada o inválida.")
   if(!file.exists(file))stopifnot(file.create(file))
   Sys.chmod(file,"0600")
   cat("\nOPENAI_API_KEY=",secret,"\n",file=file,append=TRUE,sep="")
   Sys.setenv(OPENAI_API_KEY=secret)
   message("Clave guardada en el entorno personal. Reinicie el monitor.")
 }
})
