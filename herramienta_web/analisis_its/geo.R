suppressMessages({library(sf);library(dplyr);library(readxl);library(jsonlite)})
sp <- "C:/Users/mario/AppData/Local/Temp/claude/14a2e8d69ec9e4b4/7178e4a7-1a9c-4613-812e-0a699bdfb73c/scratchpad/dist/"
s <- st_read("Capstone/UTB/TB_FINAL/UTB/distritospe/peru_dist.shp",quiet=TRUE)
s <- st_transform(s, 4326); s <- st_make_valid(s)
cat("area dup ubigeo:", sum(duplicated(s$ubigeo)), "\n")
sm <- st_simplify(st_transform(s, 32718), dTolerance=1200, preserveTopology=FALSE)
sm <- st_transform(sm, 4326); sm <- sm[!st_is_empty(sm),]
cat("n tras simplificar", nrow(sm), "\n")
# poblacion
p <- read_excel("Inteligencia sanitaria/tos_ferina/poblacion_distrito_2011_2024 (1).xlsx", col_types="text") %>% filter(ano=="2024") %>% transmute(ubigeo=ubigeo, pob24=as.numeric(pobtot))
q <- read_excel("Inteligencia sanitaria/tos_ferina/pob_2026.xlsx"); q$pob26 <- rowSums(q[,grepl("^[mf]_",names(q))], na.rm=TRUE)
q <- q %>% transmute(ubigeo=sprintf("%06s",UBIGEO), pob26) %>% mutate(ubigeo=gsub(" ","0",ubigeo))
tb <- readRDS(paste0(sp,"tb_dist_anio.rds")); dn <- readRDS(paste0(sp,"den_dist_anio.rds"))
cat("ubigeo sin geometria TB:", sum(!unique(tb$ubigeo) %in% s$ubigeo), " dengue:", sum(!unique(dn$ubigeo) %in% s$ubigeo), "\n")
cat("sin pob24:", sum(!s$ubigeo %in% p$ubigeo), " sin pob26:", sum(!s$ubigeo %in% q$ubigeo), "\n")
saveRDS(list(s=sm,p=p,q=q), paste0(sp,"geo.rds"))
cat("bytes geometria aprox:", nchar(st_as_text(st_geometry(sm)[1:50]))/50*nrow(sm), "\n")
