suppressMessages({library(readxl);library(dplyr)})
setwd("C:/Users/mario/OneDrive/Documentos/Diplomado/Capstone/UTB"); sp <- "C:/Users/mario/AppData/Local/Temp/claude/14a2e8d69ec9e4b4/7178e4a7-1a9c-4613-812e-0a699bdfb73c/scratchpad/dist/"
mes <- function(s) pmin(12, pmax(1, ceiling((s-0.5)*7/30.44)))
fix <- function(u){u <- sprintf("%06s",u); gsub(" ","0",u)}
t0 <- Sys.time()
ct <- c("skip","skip","skip","skip","numeric","numeric","skip","text","text",rep("skip",11))
x <- suppressMessages(read_excel("TB_FINAL/UTB/casos_dengue.xlsx", col_types=ct)); names(x) <- c("anio","semana","tipo","ubigeo")
cat("hist", nrow(x), format(Sys.time()-t0), "\n")
x <- x %>% filter(tipo %in% c("C","P"), anio>=2018, anio<=2025) %>% mutate(mes=mes(semana), ubigeo=fix(ubigeo)) %>% count(ubigeo, anio, mes, name="n")
saveRDS(x, paste0(sp,"den_dist_mes_hist.rds")); cat("ok", nrow(x), " total", sum(x$n), "\n")
print(x %>% group_by(anio) %>% summarise(n=sum(n)))
