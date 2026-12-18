suppressMessages(library(jsonlite))
SP <- "C:/Users/mario/AppData/Local/Temp/claude/14a2e8d69ec9e4b4/7178e4a7-1a9c-4613-812e-0a699bdfb73c/scratchpad/"; W <- "C:/Users/mario/OneDrive/Documentos/Diplomado/Capstone/UTB/Entregables_HTML/web/"
X <- fromJSON(paste0(W,"indices.json"), simplifyVector=FALSE); D <- fromJSON(paste0(W,"distritos.json"), simplifyVector=TRUE)
X$dis$ub <- D$ub; X$dis$nom <- D$nom; X$dis$prov <- D$prov; X$dis$dep <- D$dep; X$its <- NULL; X$moran <- NULL
js <- toJSON(X, auto_unbox=TRUE, na="null", digits=NA)
h <- paste(readLines(paste0(SP,"h_exp.html"), encoding="UTF-8", warn=FALSE), collapse="\n"); h <- sub("{{DATA}}", js, h, fixed=TRUE)
writeLines(enc2utf8(h), paste0(W,"expertos.html"), useBytes=TRUE); cat("expertos.html bytes:", file.size(paste0(W,"expertos.html")), "\n")
