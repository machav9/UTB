suppressMessages(library(sf)); sf_use_s2(FALSE)
setwd('ne'); bb <- st_as_sfc(st_bbox(c(xmin=-82.5,xmax=-67.5,ymin=-19.5,ymax=1), crs=4326))
rd <- function(f) st_make_valid(st_read(paste0(f,'.geojson'), quiet=TRUE))
cl <- function(x) suppressWarnings(st_intersection(st_geometry(x), bb))
path <- function(g, close) {
  g <- g[!st_is_empty(g)]; s <- character()
  for (k in seq_along(g)) {
    parts <- if (close) st_cast(g[k], 'POLYGON', warn=FALSE) else st_cast(g[k], 'LINESTRING', warn=FALSE)
    for (q in parts) {
      rings <- if (close) q else list(q)
      for (m in rings) { if (nrow(m)<2) next
        s <- c(s, paste0('M', paste(sprintf('%.1f %.1f', (m[,1]+82)*20, -m[,2]*20+4), collapse='L'), if (close) 'Z' else '')) }
    }
  }
  paste(s, collapse='')
}
paises <- rd('ne_10m_admin_0_countries'); paises <- paises[paises$ADMIN!='Peru',]
lagos <- rd('ne_10m_lakes'); rios <- rd('ne_10m_rivers_lake_centerlines'); ciu <- st_read('ne_10m_populated_places_simple.geojson', quiet=TRUE)
v <- list()
v$paises <- path(cl(paises) |> st_simplify(dTolerance=.015), TRUE)
v$lagos  <- path(cl(lagos[lagos$scalerank<=5 | grepl('Titicaca|Junín|Poop',lagos$name),]) |> st_simplify(dTolerance=.01), TRUE)
rr <- rios[rios$scalerank<=8,]; v$rios <- path(cl(rr) |> st_simplify(dTolerance=.02), FALSE)
xy <- st_coordinates(ciu); k <- xy[,1]>-82 & xy[,1]< -68 & xy[,2]> -19 & xy[,2]<0.5 & ciu$pop_max>60000
v$ciudades <- data.frame(n=ciu$name[k], x=round((xy[k,1]+82)*20,1), y=round(-xy[k,2]*20+4,1), p=ciu$pop_max[k], c=ciu$adm0name[k])
v$paisn <- NULL
jsonlite::write_json(v, 'C:/Users/mario/OneDrive/Documentos/Diplomado/Capstone/UTB/Entregables_HTML/web/base.json', auto_unbox=TRUE, dataframe='rows')
cat(sapply(v[1:3], nchar), nrow(v$ciudades), '\n')
