suppressMessages({library(dplyr);library(tidyr);library(sf);library(MASS)})
setwd("C:/Users/mario/OneDrive/Documentos/Diplomado/Capstone/UTB"); sp <- "C:/Users/mario/AppData/Local/Temp/claude/14a2e8d69ec9e4b4/7178e4a7-1a9c-4613-812e-0a699bdfb73c/scratchpad/dist/"
set.seed(2026)
nrm <- function(x) toupper(trimws(gsub("\\s+"," ",iconv(x,"UTF-8","ASCII//TRANSLIT"))))
L <- readRDS(paste0(sp,"atenc_long.rds")); dh <- readRDS(paste0(sp,"den_dist_mes_hist.rds"))
dd <- read.csv("data/TBC_SAIP_agregado/departamento_mes.csv", fileEncoding="UTF-8-BOM")
sh <- st_read("TB_FINAL/UTB/distritospe/peru_dist.shp", quiet=TRUE) %>% st_drop_geometry()
depcod <- sh %>% transmute(cod=substr(ubigeo,1,2), dep=nrm(departamen)) %>% distinct()
dd$dep <- nrm(dd$departamento); dd$cod <- depcod$cod[match(dd$dep, depcod$dep)]
L$cod <- depcod$cod[match(L$dep, depcod$dep)]
key <- paste(L$inst, L$renaes, L$estab)
act <- L %>% filter(ind=="atenc") %>% mutate(key=paste(inst,renaes,estab)) %>% group_by(key,anio) %>% summarise(k=sum(v>0,na.rm=TRUE),.groups="drop") %>% group_by(key) %>% summarise(ok=n()==8 & all(k>=6))
estables <- act$key[act$ok]; cat("establecimientos estables:", length(estables), "de", nrow(act), "\n")
L$key <- key; saveRDS(estables, paste0(sp,"estables.rds")); L <- L[L$key %in% estables,]
cat("dep sin cod en atenc:", sum(is.na(L$cod)), " en dd:", sum(is.na(dd$cod)), "\n")
meses <- expand.grid(mes=1:12, anio=2018:2025) %>% arrange(anio,mes) %>% mutate(t=row_number(), f=anio+(mes-1)/12)
covid1 <- function(a,m) as.integer((a==2020&m>=3)); covid2 <- function(a,m) as.integer(a==2021)
panel_dep <- L %>% group_by(cod,anio,mes,ind) %>% summarise(v=sum(v,na.rm=TRUE),.groups="drop") %>% pivot_wider(names_from=ind, values_from=v)
dx <- dd %>% transmute(cod, anio, mes, dx=casos_dx)
panel_dep <- panel_dep %>% left_join(dx, by=c("cod","anio","mes"))
dg <- dh %>% mutate(cod=substr(ubigeo,1,2)) %>% group_by(cod,anio,mes) %>% summarise(den=sum(n),.groups="drop")
panel_dep <- panel_dep %>% left_join(dg, by=c("cod","anio","mes")) %>% mutate(den=coalesce(den,0L)) %>% left_join(meses, by=c("anio","mes")) %>% arrange(cod,t)
# Ventanas de epidemia por departamento
vent <- panel_dep %>% group_by(cod) %>% summarise(thr=max(50, 3*quantile(den[anio<=2022],.9)), .groups="drop")
panel_dep <- panel_dep %>% left_join(vent,by="cod") %>% mutate(epi=den>=thr, E23=as.integer(epi&anio==2023), E24=as.integer(epi&anio==2024))
saveRDS(panel_dep, paste0(sp,"panel_dep_est.rds"))
print(panel_dep %>% group_by(cod) %>% summarise(m23=sum(E23), m24=sum(E24), pico=max(den)) %>% as.data.frame())
