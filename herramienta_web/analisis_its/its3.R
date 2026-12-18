suppressMessages({library(dplyr);library(tidyr)})
sp <- "C:/Users/mario/AppData/Local/Temp/claude/14a2e8d69ec9e4b4/7178e4a7-1a9c-4613-812e-0a699bdfb73c/scratchpad/dist/"
L <- readRDS(paste0(sp,"atenc_long.rds")); est <- readRDS(paste0(sp,"estables.rds")); P <- readRDS(paste0(sp,"panel_dep_est.rds"))
nrm <- function(x) toupper(trimws(gsub("\\s+"," ",iconv(x,"UTF-8","ASCII//TRANSLIT"))))
suppressMessages(library(sf)); sh <- st_read("C:/Users/mario/OneDrive/Documentos/Diplomado/Capstone/UTB/TB_FINAL/UTB/distritospe/peru_dist.shp",quiet=TRUE) %>% st_drop_geometry(); dc <- sh %>% transmute(cod=substr(ubigeo,1,2), dep=nrm(departamen)) %>% distinct(); L$cod <- dc$cod[match(L$dep, dc$dep)]
L$key <- paste(L$inst,L$renaes,L$estab); L <- L[L$key %in% est,]
P <- P %>% group_by(cod) %>% mutate(E23=if (sum(E23)>=2) E23 else 0L, E24=if (sum(E24)>=2) E24 else 0L) %>% ungroup()
W <- P %>% distinct(cod,anio,mes,E23,E24)
F <- L %>% filter(ind %in% c("sri","atenc")) %>% left_join(W, by=c("cod","anio","mes")) %>% mutate(t=(anio-2018)*12+mes, c1=as.integer(anio==2020&mes>=3), c2=as.integer(anio==2021))
fit <- function(d) { d <- d[order(d$t),]; e23 <- sum(d$E23)>=2; e24 <- sum(d$E24)>=2; if(!e23&!e24||sum(d$v)<100) return(NULL)
  f <- "v ~ splines::ns(t,5) + factor(mes) + c1 + c2"; if(e23) f <- paste(f,"+ E23"); if(e24) f <- paste(f,"+ E24")
  m <- tryCatch(suppressWarnings(glm(as.formula(f), data=d, family=quasipoisson)), error=function(e) NULL); if(is.null(m)) return(NULL)
  X0 <- model.matrix(m); for(k in c("E23","E24")) if(k %in% colnames(X0)) X0[,k] <- 0; b <- coef(m); b[is.na(b)] <- 0
  mu0 <- exp(X0 %*% b); w <- (d$E23==1|d$E24==1); data.frame(obs=sum(d$v[w]), esp=sum(mu0[w]), brecha=sum(mu0[w])-sum(d$v[w])) }
S <- F %>% filter(ind=="sri") %>% group_by(key,inst,estab,renaes,dep,prov,dist,ubigeo,cod) %>% group_modify(~{r <- fit(.x); if(is.null(r)) tibble() else r}) %>% ungroup()
cat("establecimientos con ajuste:", nrow(S), "\n"); saveRDS(S, paste0(sp,"brecha_estab.rds"))
Dd <- S %>% filter(!is.na(ubigeo)) %>% group_by(ubigeo) %>% summarise(obs=sum(obs), esp=sum(esp), brecha=sum(brecha), n_est=n(), .groups="drop"); saveRDS(Dd, paste0(sp,"brecha_dist.rds"))
cat("distritos con brecha:", nrow(Dd), " brecha total SRI:", round(sum(S$brecha)), " relativa:", round(100*sum(S$brecha)/sum(S$esp),1), "%\n")
print(S %>% arrange(desc(brecha)) %>% head(8) %>% select(estab,dist,dep,obs,esp,brecha))
# reportantes por distrito (todos los establecimientos), SRI/atenc 2023-25
R <- readRDS(paste0(sp,"atenc_long.rds")) %>% filter(anio>=2023, !is.na(ubigeo)) %>% group_by(ubigeo, ind) %>% summarise(v=sum(v,na.rm=TRUE),.groups="drop") %>% pivot_wider(names_from=ind, values_from=v)
nest <- readRDS(paste0(sp,"atenc_long.rds")) %>% filter(anio==2025, ind=="atenc", v>0, !is.na(ubigeo)) %>% distinct(ubigeo,renaes,inst) %>% count(ubigeo, name="n_rep25")
saveRDS(R %>% left_join(nest,by="ubigeo"), paste0(sp,"atenc_dist_2325.rds"))
