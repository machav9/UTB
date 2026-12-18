suppressMessages({library(dplyr);library(tidyr);library(sf);library(jsonlite);library(spdep)})
setwd("C:/Users/mario/OneDrive/Documentos/Diplomado/Capstone/UTB"); sp <- "C:/Users/mario/AppData/Local/Temp/claude/14a2e8d69ec9e4b4/7178e4a7-1a9c-4613-812e-0a699bdfb73c/scratchpad/dist/"
set.seed(11)
D <- fromJSON(paste0(sp,"distritos.json"), simplifyVector=TRUE)
ub <- D$ub; n <- length(ub); cod <- substr(ub,1,2)
tb <- readRDS(paste0(sp,"tb_dist_anio.rds")); dh <- readRDS(paste0(sp,"den_dist_mes_hist.rds")); d26 <- readRDS(paste0(sp,"den_dist_anio.rds"))
tb3 <- tb %>% filter(anio>=2023) %>% group_by(ubigeo) %>% summarise(n=sum(n)); tb3 <- tb3$n[match(ub,tb3$ubigeo)]; tb3[is.na(tb3)] <- 0
dy <- dh %>% group_by(ubigeo,anio) %>% summarise(n=sum(n),.groups="drop"); g <- function(a) {v <- dy$n[match(paste(ub,a),paste(dy$ubigeo,dy$anio))]; v[is.na(v)] <- 0; v}
dn2324 <- g(2023)+g(2024); dn26 <- d26$n[match(ub,d26$ubigeo)]; dn26[is.na(dn26)] <- 0
pob <- D$pob; pob26 <- D$pob26
# tasas suavizadas (Bayes empirico global) por 100 mil
eb <- function(cases, py) { ok <- py>0; r <- cases/py; m <- sum(cases[ok])/sum(py[ok]); s2 <- max(1e-12, sum(py[ok]*(r[ok]-m)^2)/sum(py[ok]) - m/mean(py[ok])); w <- s2/(s2+m/py); w[!ok] <- 0; out <- w*r+(1-w)*m; out[!ok] <- m; out*1e5 }
tb_r <- eb(tb3, pob*3); dn_r <- eb(dn2324, pob*2); d26_r <- eb(dn26, pob26)
br <- readRDS(paste0(sp,"brecha_dist.rds")); a25 <- readRDS(paste0(sp,"atenc_dist_2325.rds"))
brel <- (br$brecha/br$esp)[match(ub,br$ubigeo)]; nb <- br$n_est[match(ub,br$ubigeo)]
ITS0 <- readRDS(paste0(sp,"its_dep_est.rds")); epi_ok <- (ITS0$R %>% filter(ind=="sri") %>% group_by(cod) %>% summarise(m=sum(meses)) %>% filter(m>=4))$cod; cat("deptos con epidemia usable:", epi_ok, "\n")
brel[!(cod %in% epi_ok)] <- 0
capt <- (a25$sri/a25$atenc*100)[match(ub,a25$ubigeo)]; atn <- a25$atenc[match(ub,a25$ubigeo)]; capt[is.na(atn)|atn<1000] <- NA
rep10 <- a25$n_rep25[match(ub,a25$ubigeo)]/pob*1e4; rep10[is.na(rep10)] <- 0
dat <- fromJSON("TB_FINAL/UTB/desarrollo_utb/12_sigtb/salidas/datos.json", simplifyVector=TRUE)$data
dep <- data.frame(cod=sprintf("%02d",as.integer(dat$codigo)), nbi=dat$nbi_valor, pobreza=dat$pobreza_2025, med=dat$medicos_10mil_ref2025, enf=dat$enfermeros_10mil_ref2025, inu=dat$inundacion_pct_solo_clasificados_2023, mov=dat$movimientos_pct_solo_clasificados_2023, nom=dat$departamento)
m <- match(cod, dep$cod); nbi <- dep$nbi[m]; per <- dep$med[m]+dep$enf[m]; amb <- pmax(dep$inu[m],dep$mov[m],na.rm=TRUE)
pct <- function(x, inv=FALSE) { r <- rank(x, na.last="keep", ties.method="average"); p <- 100*(r-1)/(sum(!is.na(x))-1); if (inv) 100-p else p }
C <- data.frame(N1=pct(tb_r), N2=pct(capt,TRUE), N3=pmin(100,pmax(0,brel)/0.25*100), N4=pct(nbi), D1=pct(0.5*pct(dn_r)+0.5*pct(d26_r)), D2=pct(rep10,TRUE), D3=pct(per,TRUE), D4=pct(amb))
# Moran y LISA
s <- st_read("TB_FINAL/UTB/distritospe/peru_dist.shp", quiet=TRUE) %>% st_transform(32718) %>% st_make_valid(); s <- s[match(ub, s$ubigeo),]
nbq <- poly2nb(s, queen=TRUE); lw <- nb2listw(nbq, style="W", zero.policy=TRUE)
lisa <- function(x) { x <- as.numeric(x); mi <- moran.test(x, lw, zero.policy=TRUE); lm <- localmoran_perm(x, lw, nsim=499, zero.policy=TRUE, iseed=1); z <- as.numeric(scale(x)); lag <- lag.listw(lw, z, zero.policy=TRUE)
  p <- lm[,"Pr(z != E(Ii))"]; if (is.null(p)) p <- lm[,ncol(lm)]; cl <- ifelse(p>=.05,0, ifelse(z>0&lag>0,1, ifelse(z<0&lag<0,2, ifelse(z<0&lag>0,3,4)))); cl[is.na(cl)] <- 0
  list(I=unname(mi$estimate[1]), p=mi$p.value, cl=as.integer(cl)) }
L1 <- lisa(log(tb_r)); L2 <- lisa(log(d26_r))
cat("Moran TB:", round(L1$I,3), L1$p, " dengue2026:", round(L2$I,3), L2$p, "\n"); print(table(L1$cl)); print(table(L2$cl))
saveRDS(list(ub=ub,cod=cod,C=C,tb_r=tb_r,dn_r=dn_r,d26_r=d26_r,brel=brel,capt=capt,rep10=rep10,nbi=nbi,per=per,amb=amb,L1=L1,L2=L2,dep=dep), paste0(sp,"idx.rds"))
# --- Indicadores departamentales y salida JSON ---
Pd <- readRDS(paste0(sp,"panel_dep_est.rds")); Pall <- readRDS(paste0(sp,"panel_dep.rds")); ITS <- readRDS(paste0(sp,"its_dep_est.rds")); DID <- readRDS(paste0(sp,"did_est.rds"))
ep <- ITS$R %>% filter(ind=="sri") %>% group_by(cod) %>% summarise(b=sum(brecha), e=sum(esp), .groups="drop")
brel_dep <- ifelse(dep$cod %in% epi_ok & dep$cod %in% ep$cod, ep$b[match(dep$cod,ep$cod)]/ep$e[match(dep$cod,ep$cod)], 0)
tbd <- tapply(tb3, cod, sum)[dep$cod]; pobd <- tapply(pob, cod, sum)[dep$cod]
cap_d <- Pall %>% filter(anio>=2023) %>% group_by(cod) %>% summarise(r=sum(sri)/sum(atenc)*100); capd <- cap_d$r[match(dep$cod,cap_d$cod)]
dn_d <- tapply(dn2324, cod, sum)[dep$cod]/pobd/2*1e5; d26d <- tapply(dn26, cod, sum)[dep$cod]/tapply(pob26,cod,sum)[dep$cod]*1e5
rep_d <- tapply(a25$n_rep25[match(ub,a25$ubigeo)], cod, function(x) sum(x,na.rm=TRUE))[dep$cod]/pobd*1e4
Cd <- data.frame(N1=pct(as.numeric(tbd/pobd/3*1e5)), N2=pct(capd,TRUE), N3=pmin(100,pmax(0,brel_dep)/0.25*100), N4=pct(dep$nbi), D1=pct(0.5*pct(as.numeric(dn_d))+0.5*pct(as.numeric(d26d))), D2=pct(as.numeric(rep_d),TRUE), D3=pct(dep$med+dep$enf,TRUE), D4=pct(pmax(dep$inu,dep$mov,na.rm=TRUE)))
int <- function(x) { v <- round(x); v[is.na(v)] <- NA; as.list(ifelse(is.na(v), NA, as.integer(v))) }
lst <- function(df) lapply(df, function(v) { z <- round(v); z[is.na(z)] <- -1; as.integer(z) })
# series descriptivas y ITS
ser <- lapply(sort(unique(Pd$cod)), function(cc) { d <- Pd[Pd$cod==cc,]; d <- d[order(d$t),]; list(atenc=as.integer(d$atenc), sri=as.integer(d$sri), srex=as.integer(d$srex), dx=as.integer(d$dx), den=as.integer(d$den), E23=as.integer(Pd$E23[Pd$cod==cc][order(Pd$t[Pd$cod==cc])]), E24=as.integer(Pd$E24[Pd$cod==cc][order(Pd$t[Pd$cod==cc])])) }); names(ser) <- sort(unique(Pd$cod))
Rr <- ITS$R; Rr$rr <- round(Rr$rr,3); Rr$lo <- round(Rr$lo,3); Rr$hi <- round(Rr$hi,3); Rr$obs <- round(Rr$obs); Rr$esp <- round(Rr$esp); Rr$brecha <- round(Rr$brecha); Rr$b_lo <- round(Rr$b_lo); Rr$b_hi <- round(Rr$b_hi)
cf <- lapply(names(ITS$S), function(k) as.integer(round(ITS$S[[k]]$cf))); names(cf) <- gsub(" ","_",names(ITS$S))
est <- readRDS(paste0(sp,"brecha_estab.rds")) %>% mutate(rel=brecha/esp) %>% filter(esp>=300, brecha>0) %>% arrange(desc(rel)) %>% head(40)
EST <- lapply(seq_len(nrow(est)), function(i) list(n=est$estab[i], d=est$dist[i], p=est$dep[i], u=est$ubigeo[i], o=round(est$obs[i]), e=round(est$esp[i])))
DID$rr <- round(DID$rr,3); DID$lo <- round(DID$lo,3); DID$hi <- round(DID$hi,3)
names_c <- c("Carga de TB","Captación de sintomáticos","Brecha de detección en epidemias","Vulnerabilidad social","Exposición a dengue","Red de establecimientos","Personal de salud","Exposición ambiental")
OUT <- list(crit=c("N1","N2","N3","N4","D1","D2","D3","D4"), nom=names_c, w0=c(40,25,20,15,40,25,15,20),
  dis=list(C=lst(C), tbr=round(tb_r,1), dn=round(dn_r,1), d26=round(d26_r,1), capt=round(capt,2), brel=round(brel*100,1), rep=round(rep10,2), l1=L1$cl, l2=L2$cl, nest=ifelse(is.na(nb),0L,as.integer(nb))),
  dep=list(cod=dep$cod, nom=dep$nom, C=lst(Cd)), moran=list(tb=list(I=round(L1$I,3), p=L1$p), dn=list(I=round(L2$I,3), p=L2$p)),
  its=list(R=Rr, did=DID, ser=ser, cf=cf, meses=sprintf("%d-%02d",rep(2018:2025,each=12),1:12)), est=EST)
jsonlite::write_json(OUT, paste0(sp,"indices.json"), auto_unbox=TRUE, na="null", digits=NA)
cat("indices.json bytes:", file.size(paste0(sp,"indices.json")), "\n")
cat("brecha rel dep: "); print(round(setNames(brel_dep, dep$nom)[brel_dep!=0],3)); print(table(rowSums(!is.na(C[,1:4]))>=3)); print(summary(C))
