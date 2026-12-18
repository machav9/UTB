library(data.table)
library(readxl)
library(fixest)
library(jsonlite)
out="analisis_utb"
norm=function(s) toupper(stringi::stri_trans_general(trimws(s),"Latin-ASCII"))
tb=as.data.table(read_excel(Sys.glob("Base_TB*")[1]))
deps=unique(tb$departamento)
stopifnot(length(deps)==25, !anyDuplicated(tb[,.(departamento,anio)]))
panel=CJ(id=1:25,anio=2015:2025)[,departamento:=deps[id]]
panel=merge(panel,tb,all.x=T,by=c("departamento","anio"))
panel[,d:=norm(departamento)]
long=function(pattern,sheet,field){
 x=as.data.table(read_excel(Sys.glob(pattern)[1],sheet=sheet,skip=3,col_types="text"));setnames(x,1,'d')
 setnames(x,sub(' \\(jul\\)$','',names(x)));x[,d:=norm(d)];x[d=="PROV. CONST. DEL CALLAO",d:="CALLAO"];x[d=="DEPARTAMENTO DE LIMA 1/",d:="LIMA"]
 x=melt(x[d %in% panel$d],id.vars="d",measure.vars=intersect(as.character(2015:2025),names(x)),variable.name="anio",value.name=field)
 x[,anio:=as.integer(as.character(anio))];x[,(field):=as.numeric(get(field))];x}
for(x in list(long('Poblacion*',1,'notificados'),long('RRHH*','Enfermeros primer nivel','enfermeros'),fread(file.path(out,'dengue.csv')))) panel=merge(panel,x,by=c('d','anio'),all.x=T)
panel[is.na(dengue),dengue:=0L]
f=as.data.table(read_excel(Sys.glob("CENEPRED/2_excel/Tabla 2*")[1]));setnames(f,c(1,7,9),c('d','pop','nivel'))
f[,d:=norm(d)];expo=f[,.(inundacion=100*sum(pop[nivel %in% c('Alto','Muy alto')],na.rm=T)/sum(pop,na.rm=T)),by=d]
panel=merge(panel,expo,by='d',all.x=T)
readend=function(y,p){
 f=list.files(paste0('endes/',y),pattern=paste0('^',p,'.*\\.(dbf|csv)$'),ignore.case=T,recursive=T,full.names=T)[1]
 x=if(y<2020) as.data.table(foreign::read.dbf(f)) else fread(f,encoding='Latin-1')
 setnames(x,toupper(names(x)));x}
survey=rbindlist(lapply(2015:2025,function(y){
 f=list.files(paste0('enaho/',y),pattern='-100.csv$',recursive=T,full.names=T,ignore.case=T)[1]
 cols=c('UBIGEO','FACTOR07','NBI2','P110','P111A','P1121')
 hdr=names(fread(f,nrows=0,encoding='Latin-1'))
 x=fread(f,select=hdr[match(cols,toupper(hdr))],encoding='Latin-1');setnames(x,cols)
 x[,id:=as.integer(as.numeric(UBIGEO)%/%10000)];x[,def:=fifelse(is.na(P110)|is.na(P111A)|is.na(P1121),NA,P110>3|P111A>2|P1121==0)]
 a=x[FACTOR07>0,.(hacinamiento=100*weighted.mean(NBI2,FACTOR07,na.rm=T), deficit=100*weighted.mean(def,FACTOR07,na.rm=T)),by=id]
 s=readend(y,'csalud01');h=readend(y,'rech0')
 geo=unique(h[,.(cluster=as.integer(HV001),id=as.integer(HV024))]);stopifnot(!anyDuplicated(geo$cluster))
 s[,cluster:=as.integer(QHCLUSTER)];s=merge(s,geo,by='cluster');wt=grep('^PESO15',names(s),value=T)
 s[,w:=if(length(wt)) as.numeric(chartr(",",".",as.character(get(wt[1])))) else 1]
 b=s[QS500 %in% 1:2 & w>0,.(tos=100*weighted.mean(QS500==1,w),n_tos=.N),by=id]
 merge(a,b,by='id',all=T)[, proporcion_muestral:=!length(wt)][,anio:=y]
}))
panel=merge(panel,survey,by=c('id','anio'),all.x=T)
nbi=fread('enaho_anual.csv')[nivel=='departamento',.(id=as.integer(codigo),anio,nbi=nbi_hogares_pct,nbi_inf=nbi_hogares_ic95_inf_pct,nbi_sup=nbi_hogares_ic95_sup_pct)]
panel=merge(panel,nbi,by=c('id','anio'),all.x=T)
panel[, `:=`(sr=100*sr_identificados/atenciones_mayores_15,dx=1e5*casos_nuevos/poblacion,inc=1e5*dengue/poblacion,rrhh=1e4*enfermeros/poblacion)]
panel[,presion:=log2(1+inc)]
models=rbindlist(lapply(c('sr','dx','pct_abandono_tto'),function(v)rbindlist(lapply(c('Principal','Sin 2020–2021','Hasta 2024'),function(k){
 x=panel[if(k=='Principal') rep(TRUE,.N) else if(k=='Hasta 2024') anio<2025 else !(anio %in% 2020:2021)]
 m=feols(as.formula(paste(v,'~ presion | id + anio')),x,vcov=~id);b=confint(m);data.table(variable=v,escenario=k,n=nobs(m),beta=coef(m)[1],li=b[1],ls=b[2])
}))))
keep=c('departamento','anio','dengue','inc','sr','dx','notificados','casos_nuevos','pct_abandono_tto','inundacion','rrhh','hacinamiento','deficit','nbi','nbi_inf','nbi_sup','tos','n_tos','proporcion_muestral','sr_identificados','atenciones_mayores_15','poblacion')
stopifnot(nrow(panel)==275,!anyDuplicated(panel[,.(id,anio)]))
fwrite(panel[,..keep],file.path(out,'panel.csv'));fwrite(models,file.path(out,'modelos.csv'));print(models)
