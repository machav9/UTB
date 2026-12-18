suppressMessages({library(readxl);library(dplyr)})
setwd("C:/Users/mario/OneDrive/Documentos/Diplomado/Capstone/UTB")
out <- "C:/Users/mario/AppData/Local/Temp/claude/14a2e8d69ec9e4b4/7178e4a7-1a9c-4613-812e-0a699bdfb73c/scratchpad/dist/"
cs <- read_excel("data/TBC_SAIP/Listado de Casos anonimiados 2018-1S 2026_preliminar.xlsx", col_types="text")
cs <- cs[, c("UBIGEO","Fecha de Diagnostico de TB","Condicion de ingreso")]
names(cs) <- c("ubigeo","fdx","cond")
cat("filas", nrow(cs), "\n"); print(head(cs$fdx)); print(table(cs$cond, useNA="a"))
f <- suppressWarnings(as.Date(as.numeric(cs$fdx), origin="1899-12-30"))
f2 <- as.Date(cs$fdx, optional=TRUE); f[is.na(f)] <- f2[is.na(f)]
cs$anio <- as.integer(format(f,"%Y")); cs$ubigeo <- sprintf("%06s", cs$ubigeo); cs$ubigeo <- gsub(" ","0",cs$ubigeo)
print(table(cs$anio,useNA="a")); print(sum(nchar(cs$ubigeo)!=6)); 
tb <- cs %>% filter(!is.na(anio), anio>=2018, anio<=2025) %>% count(ubigeo, anio, name="n")
saveRDS(tb, paste0(out,"tb_dist_anio.rds"))
cat("distritos con TB", n_distinct(tb$ubigeo), "\n")
dg <- read_excel("data/dengue/dengue_2026.xlsx", col_types="text")
dg <- dg[, c("ANO","UBIGEO","TIPO_DX","DIAGNOSTIC")]; print(table(dg$ANO)); print(table(dg$TIPO_DX)); 
d <- dg %>% filter(TIPO_DX %in% c("C","P")) %>% count(ubigeo=UBIGEO, anio=as.integer(ANO), name="n")
saveRDS(d, paste0(out,"den_dist_anio.rds")); print(head(d)); cat("dist dengue", n_distinct(d$ubigeo),"\n")
