suppressMessages({library(readxl);library(dplyr);library(tidyr)})
setwd("C:/Users/mario/OneDrive/Documentos/Diplomado/Capstone/UTB"); sp <- "C:/Users/mario/AppData/Local/Temp/claude/14a2e8d69ec9e4b4/7178e4a7-1a9c-4613-812e-0a699bdfb73c/scratchpad/dist/"
cat("fixest", requireNamespace("fixest",quietly=TRUE), "\n")
t0 <- Sys.time()
x <- suppressMessages(read_excel("data/TBC_SAIP/Atenciones y SR_2018-2025_fc 040126.xlsx", skip=3, col_types="text"))
cat("filas", nrow(x), " t", format(Sys.time()-t0), "\n"); print(names(x))
names(x) <- c("anio","inst","disa","renaes","estab","dep","prov","dist","ind","m1","m2","m3","m4","m5","m6","m7","m8","m9","m10","m11","m12")
print(table(x$ind)); print(table(x$anio)); print(length(unique(x$renaes)))
saveRDS(x, paste0(sp,"atenc_raw.rds"))
