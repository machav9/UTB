suppressMessages({library(dplyr);library(tidyr);library(MASS)})
sp <- "C:/Users/mario/AppData/Local/Temp/claude/14a2e8d69ec9e4b4/7178e4a7-1a9c-4613-812e-0a699bdfb73c/scratchpad/dist/"
set.seed(2026)
P <- readRDS(paste0(sp,"panel_dep_est.rds"))
P <- P %>% group_by(cod) %>% mutate(E23=if (sum(E23)>=2) E23 else 0L, E24=if (sum(E24)>=2) E24 else 0L) %>% ungroup()
P$c1 <- as.integer(P$anio==2020 & P$mes>=3); P$c2 <- as.integer(P$anio==2021)
OUT <- list(capt=list(y="sri",off="atenc"), exam=list(y="srex",off="sri"), atenc=list(y="atenc"), sri=list(y="sri"), srex=list(y="srex"), dx=list(y="dx"))
fit1 <- function(d, spec, nsim=400) {
  d <- d[order(d$t),]; y <- d[[spec$y]]; off <- if (!is.null(spec$off)) log(pmax(d[[spec$off]],1)) else rep(0,nrow(d))
  e23 <- sum(d$E23)>=2; e24 <- sum(d$E24)>=2; if (!e23 & !e24) return(NULL)
  d$o <- off; d$yy <- y
  f <- "yy ~ splines::ns(t,8) + factor(mes) + c1 + c2" ; if (e23) f <- paste(f,"+ E23"); if (e24) f <- paste(f,"+ E24")
  m <- tryCatch(suppressWarnings(glm(as.formula(f), data=d, family=quasipoisson, offset=o)), error=function(e) NULL); if (is.null(m)) return(NULL)
  b <- coef(m); V <- vcov(m); ok <- !is.na(b); b[!ok] <- 0
  X <- model.matrix(m); X0 <- X; for (k in c("E23","E24")) if (k %in% colnames(X0)) X0[,k] <- 0
  B <- mvrnorm(nsim, b[ok], V[ok,ok]); mu0 <- exp(X0[,ok,drop=FALSE] %*% t(B) + off)
  res <- list()
  for (k in c("E23","E24")) if (k %in% names(b)) { w <- d[[k]]==1; se <- sqrt(V[k,k])
    obs <- sum(y[w]); br <- colSums(mu0[w,,drop=FALSE]) - obs
    res[[k]] <- data.frame(epi=ifelse(k=="E23",2023,2024), meses=sum(w), rr=exp(b[k]), lo=exp(b[k]-1.96*se), hi=exp(b[k]+1.96*se), obs=obs, esp=mean(colSums(mu0[w,,drop=FALSE])), brecha=mean(br), b_lo=quantile(br,.025), b_hi=quantile(br,.975)) }
  list(res=do.call(rbind,res), ser=data.frame(t=d$t, obs=y, cf=rowMeans(mu0)))
}
R <- list(); S <- list()
for (cod in unique(P$cod)) { d <- P[P$cod==cod,]; for (o in names(OUT)) { r <- fit1(d, OUT[[o]]); if (!is.null(r)) { x <- r$res; x$cod <- cod; x$ind <- o; R[[length(R)+1]] <- x; if (o %in% c("sri","srex","atenc","dx")) S[[paste(cod,o)]] <- r$ser } } }
R <- do.call(rbind, R); rownames(R) <- NULL; saveRDS(list(R=R,S=S), paste0(sp,"its_dep_est.rds"))
cat("ajustes:", nrow(R), "\n"); print(R %>% filter(ind %in% c("sri","srex","dx","capt")) %>% mutate(across(c(rr,lo,hi,brecha),~round(.,2))) %>% dplyr::select(cod,ind,epi,meses,rr,lo,hi,brecha) %>% head(40))
# DID pooled con efectos fijos de departamento y de mes-anio
pool <- list()
for (o in names(OUT)) { spec <- OUT[[o]]; d <- P; d$yy <- d[[spec$y]]; d$o <- if (!is.null(spec$off)) log(pmax(d[[spec$off]],1)) else 0
  m <- suppressWarnings(glm(yy ~ factor(cod) + factor(t) + E23 + E24, data=d, family=quasipoisson, offset=o)); sm <- summary(m)$coefficients
  for (k in c("E23","E24")) pool[[length(pool)+1]] <- data.frame(ind=o, epi=ifelse(k=="E23",2023,2024), rr=exp(sm[k,1]), lo=exp(sm[k,1]-1.96*sm[k,2]), hi=exp(sm[k,1]+1.96*sm[k,2])) }
pool <- do.call(rbind,pool); saveRDS(pool, paste0(sp,"did_est.rds")); print(pool %>% mutate(across(c(rr,lo,hi),~round(.,3))))
