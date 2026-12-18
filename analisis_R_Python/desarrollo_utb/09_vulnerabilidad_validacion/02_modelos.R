suppressPackageStartupMessages({library(data.table);library(fixest)})
setFixest_nthreads(1);setDTthreads(1)
n=fread('nbi_2015_2025.csv')
a=fread('../05_paneles/anual.csv')
d=fread('../05_paneles/historico_tb.csv')
s=fread('../05_paneles/semanal.csv')
co=s[anio<=2025,.(C=if(all(is.na(confirmados)))NA_real_ else as.numeric(sum(confirmados,na.rm=T))),by=.(codigo,anio)]
d=merge(d,co,by=c('codigo','anio'))
d[,confirmada:=log2(1+100000*C/poblacion)]
prev=rbind(n[,.(codigo,anio,indicador,valor,precision)],a[anio%in%2019:2025,.(codigo,anio,indicador='delgadez',valor=delgadez,precision=calidad_delgadez)],a[anio%in%2019:2025,.(codigo,anio,indicador='obesidad',valor=obesidad,precision=calidad_obesidad)])
prev[,anio:=anio+1L]
outcomes=c('captacion','casos_nuevos','contactos_censados','contactos_examinados')
mods=c('nbi','vivienda',paste0('NBI',1:5),'delgadez','obesidad')
model=function(y,v,scenario,omit=0){
 b=merge(d,prev[indicador==v],by=c('codigo','anio'))
 if(omit>0)b=b[codigo!=omit]
 if(scenario=='Sin pandemia')b=b[!anio%in%2020:2021]
 if(scenario=='Hasta 2024')b=b[anio<2025]
 if(scenario=='Confirmados')b[,presion:=confirmada]
 if(scenario=='Sin Lima')b=b[codigo!=15]
 if(scenario=='CV valido')b=b[precision=='CV ≤ 15%']
 b=b[is.finite(presion)&is.finite(get(y))&is.finite(valor)]
 b=b[,.SD[rep(.N>=2,.N)],by=codigo]
 if(uniqueN(b$codigo)<10 || nrow(b)<40)return(NULL)
 q=as.numeric(quantile(b$valor,c(.25,.5,.75)))
 b[,z:=(valor-q[2])/10]
 make=function(rhs){
 f=as.formula(paste(y,'~',rhs,'|codigo+anio'))
 if(y=='captacion')feols(f,b,vcov=~codigo) else fepois(f,b,vcov=~codigo,offset=~log(poblacion))
 }
 m=make('presion*z');m0=make('presion')
 stopifnot(nobs(m)==nrow(b),length(coef(m))==3,nobs(m0)==nrow(b))
 if(y!='captacion')stopifnot(m$convStatus)
 L=cbind(1,0,(q-q[2])/10)
 V=vcov(m);sl=drop(L%*%coef(m));G=uniqueN(b$codigo);crit=qt(.975,G-1)
 e=crit*sqrt(diag(L%*%V%*%t(L)))
 int=unname(coef(m)[3]);ie=crit*sqrt(V[3,3])
 tr=if(y=='captacion')identity else exp
 data.table(escenario=scenario,actividad=y,modificador=v,desde=min(b$anio),hasta=max(b$anio),n=nrow(b),territorios=G,referencial_o_sin_cv=sum(b$precision!='CV ≤ 15%'),escala=if(y=='captacion')'Cambio por 100 atenciones' else 'Razón de tasas',interaccion_10pp=tr(int),li=tr(int-ie),ls=tr(int+ie),p=2*pt(-abs(int/sqrt(V[3,3])),G-1),sin_interaccion=tr(unname(coef(m0)[1])),p25=q[1],efecto25=tr(sl[1]),li25=tr(sl[1]-e[1]),ls25=tr(sl[1]+e[1]),p50=q[2],efecto50=tr(sl[2]),li50=tr(sl[2]-e[2]),ls50=tr(sl[2]+e[2]),p75=q[3],efecto75=tr(sl[3]),li75=tr(sl[3]-e[3]),ls75=tr(sl[3]+e[3]))
}
out=list()
for(sc in c('Principal','Sin pandemia','Hasta 2024','Confirmados','Sin Lima','CV valido')){
 for(y in outcomes)for(v in mods)out[[paste(sc,y,v)]]=model(y,v,sc)
}
res=rbindlist(out)
res[,holm:=p.adjust(p,'holm'),by=escenario]
stopifnot(nrow(res[escenario=='Principal'])==36)
fwrite(res,'modelos_sensibilidad.csv',bom=T)
fwrite(res[escenario=='Principal'][order(p)],'interacciones.csv',bom=T)
fwrite(n[,.(n=.N,precisas=sum(precision=='CV ≤ 15%'),referenciales=sum(precision=='Referencial'),sin_cv=sum(precision=='Sin CV')),by=.(anio,indicador)],'precision.csv',bom=T)
print(res[escenario=='Principal'][order(p)][1:8,.(actividad,modificador,n,p,holm,interaccion_10pp,li,ls)])
capture.output(sessionInfo(),file='entorno_R.txt')
loo=rbindlist(lapply(c('nbi','vivienda','NBI3'),function(v)rbindlist(lapply(unique(d[is.finite(presion),codigo]),function(k)model('casos_nuevos',v,'Excluir uno',k)[,excluido:=d[codigo==k,departamento][1]]))))
fwrite(loo,'influencia.csv',bom=T)
# Separar contexto medio territorial y desviación respecto de su propia media
wc=rbindlist(lapply(c("nbi","vivienda","NBI3"),function(v){
 z=merge(d,prev[indicador==v],by=c("codigo","anio"))[is.finite(presion)&is.finite(casos_nuevos)&is.finite(valor)]
 z=z[,.SD[rep(.N>1,.N)],by=codigo]
 z[,media:=mean(valor)/10,by=codigo];z[,desvio:=valor/10-media]
 z[,media:=media-mean(media)]
 fit=fepois(casos_nuevos~presion+desvio+presion:media+presion:desvio|codigo+anio,z,vcov=~codigo,offset=~log(poblacion))
 stopifnot(fit$convStatus)
 j=grep(':',names(coef(fit)))
 data.table(modificador=v,termino=names(coef(fit))[j],razon=unname(exp(coef(fit)[j])),li=unname(exp(confint(fit)[j,1])),ls=unname(exp(confint(fit)[j,2])),p=unname(2*pt(-abs(coef(fit)[j]/se(fit)[j]),uniqueN(z$codigo)-1)))
}))
wc[,holm:=p.adjust(p,'holm')]
fwrite(wc,'contraste_interno.csv',bom=T)
