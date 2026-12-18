suppressMessages({library(sf);library(dplyr);library(jsonlite)})
sp <- "C:/Users/mario/AppData/Local/Temp/claude/14a2e8d69ec9e4b4/7178e4a7-1a9c-4613-812e-0a699bdfb73c/scratchpad/dist/"
s <- st_read("Capstone/UTB/TB_FINAL/UTB/distritospe/peru_dist.shp",quiet=TRUE) %>% st_transform(4326) %>% st_make_valid()
g <- readRDS(paste0(sp,"geo.rds")); p <- g$p; q <- g$q
sm <- st_transform(st_simplify(st_transform(s,32718), dTolerance=1000, preserveTopology=TRUE),4326)
sm <- sm[!st_is_empty(sm),]; cat("distritos:", nrow(sm), "\n")
tb <- readRDS(paste0(sp,"tb_dist_anio.rds")); dn <- readRDS(paste0(sp,"den_dist_anio.rds"))
yrs <- 2018:2025
M <- matrix(NA_integer_, nrow(sm), length(yrs)); rownames(M) <- sm$ubigeo
for (i in seq_len(nrow(tb))) { r <- tb$ubigeo[i]; if (r %in% rownames(M)) M[r, tb$anio[i]-2017] <- tb$n[i] }
M[is.na(M)] <- 0L
den <- setNames(rep(0L,nrow(sm)), sm$ubigeo); d2 <- dn %>% filter(ubigeo %in% sm$ubigeo); den[d2$ubigeo] <- d2$n
pob24 <- p$pob24[match(sm$ubigeo,p$ubigeo)]; pob26 <- q$pob26[match(sm$ubigeo,q$ubigeo)]
# privacidad: conteos 1-4 -> -1 (suprimido)
supr <- function(v) ifelse(v>=1 & v<5, -1L, v)
tb3 <- rowSums(M[,yrs>=2023]); tb8 <- rowSums(M)
ring <- function(m) as.integer(round(as.vector(t(m[,1:2]))*1000))  # lon,lat *1000
geom <- lapply(seq_len(nrow(sm)), function(i){ gg <- st_geometry(sm)[[i]]
  polys <- if (inherits(gg,"MULTIPOLYGON")) lapply(gg, function(x) x[[1]]) else list(gg[[1]])
  lapply(polys, ring) })
D <- list(
  anios=yrs, ub=sm$ubigeo, nom=sm$distrito, prov=sm$provincia, dep=sm$departamen,
  pob=as.integer(round(pob24)), pob26=as.integer(round(pob26)),
  tb=lapply(seq_len(nrow(M)), function(i) supr(M[i,])),
  tb3=supr(as.integer(tb3)), den26=supr(as.integer(den)),
  g=geom)
# rotulos: tasa TB 2023-25 por 100 mil (solo si >=5 casos), dengue 2026 por 100 mil (solo si >=5)
writeLines(toJSON(D, auto_unbox=TRUE, na="null"), paste0(sp,"distritos.json"), useBytes=TRUE)
cat("bytes:", file.size(paste0(sp,"distritos.json")), "\n")
cat("distritos con TB3>=5:", sum(tb3>=5), " dengue>=5:", sum(den>=5), "\n")
