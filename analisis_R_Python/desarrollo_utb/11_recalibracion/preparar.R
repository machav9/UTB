library(data.table);library(sf)
sf_use_s2(FALSE)
root='desarrollo_utb/'
read=function(x)fread(paste0(root,x),na.strings=c('','NA'))
s=read('05_paneles/semanal.csv')[anio==2026 & se<=47,.(codigo,inicio,casos)]
p=read('05_paneles/prospectivo.csv')[inicio>as.IDate('2026-11-22'),.(codigo,inicio,previstos,inferior,superior)]
tb=read('05_paneles/historico_tb.csv')[,.(codigo,anio,captacion,examen,contactos)]
r=rbind(read('08_multicriterio_nbi/prioridad_observado.csv'),read('08_multicriterio_nbi/prioridad_previsto.csv'))
b=jsonlite::fromJSON('desarrollo_utb/08_multicriterio_nbi/datos.json')$data
b$codigo=as.integer(b$codigo)
geo=st_read('analisis_utb/peru.geojson',quiet=T);geo$codigo=as.integer(geo$FIRST_IDDP)
stopifnot(nrow(geo)==25,setequal(geo$codigo,b$codigo),nrow(r)==50)
e=fread('tb_eess.csv')[is.finite(longitud)&is.finite(latitud),.(lon=longitud,lat=latitud,nombre=paste(nombre,categoria,sep=' · '),tipo='Salud')]
z=rbindlist(lapply(c('inundacion','escenario_mov_masa'),function(k){
 f=list.files('CENEPRED',paste0('zonas_criticas_',k,'.shp$'),recursive=T,full.names=T)
 g=st_coordinates(st_transform(st_read(f,quiet=T),4326))
 data.table(lon=g[,1],lat=g[,2],nombre='Zona crítica · CENEPRED',tipo=if(k=='inundacion')'Inundación' else 'Movimiento en masa')
}))
pts=rbind(e,z)
dist=st_read('distritospe/peru_dist.shp',quiet=T)
idx=st_intersects(st_as_sf(pts,coords=c('lon','lat'),crs=4326),dist)
pts[,codigo:=as.integer(substr(dist$ubigeo[vapply(idx,function(x)if(length(x)==1)x else NA_integer_,integer(1))],1,2))]
print(pts[,.(n=.N,sin_distrito=sum(is.na(codigo))),by=tipo])
pts=pts[!is.na(codigo)]
m=read('11_recalibracion/calibracion.csv');u=read('11_recalibracion/cupos.csv');d=read('11_recalibracion/beneficio.csv');x=read('11_recalibracion/predicciones.csv')
ef=read('07_modelamiento/principal.csv')[1:3]
save(s,p,tb,r,b,geo,pts,m,u,d,x,ef,file='MonitorTB/base.RData',compress='gzip')
file.copy('desarrollo_utb/08_multicriterio_nbi/Panel_UTB.html','MonitorTB/www/expertos.html',overwrite=T)
