suppressPackageStartupMessages({library(data.table);library(fixest)})
setFixest_nthreads(1);setDTthreads(1)
read=function(n) fread(paste0('../05_paneles/',n,'.csv'),encoding="UTF-8")
savecsv=function(d,n){t=copy(d);if('codigo'%in%names(t))t[,codigo:=sprintf('%02d',as.integer(codigo))];fwrite(t,paste0(n,'.csv'),bom=TRUE)}
d=read('historico_tb');s=read('sensibilidad');w=read('semanal')
stopifnot(nrow(d)==200,!anyDuplicated(d,by=c('codigo','anio')),nrow(s)==800)
s[,presion:=log2(1+incidencia)]
tot=w[,.(confirmados=if(all(is.na(confirmados))) NA_real_ else as.numeric(sum(confirmados,na.rm=TRUE))),by=.(codigo,anio)]
d=merge(d,tot,by=c('codigo','anio'),all.x=T)
d[,confirmada:=log2(1+1e5*confirmados/poblacion)]
d[,pico:=log2(1+tasa_pico_4s)]
lagged=read('anual')[,.(codigo,anio=anio+1,enfermeria=enfermeria_10mil,hacinamiento_pre=hacinamiento,pobreza_pre=pobreza,obesidad_pre=obesidad,delgadez_pre=delgadez,calidad_delgadez_pre=calidad_delgadez,previa=presion)]
d=merge(d,lagged,by=c('codigo','anio'),all.x=T)
stopifnot(nrow(d)==200,all.equal(d$presion,log2(1+d$incidencia),tolerance=1e-8)==TRUE)
# Bootstrap restringido con pesos de Rademacher, efectos fijos reestimados por proyección ortogonal.
wild=function(z,y,x,seed){
 X=model.matrix(~factor(codigo)+factor(anio),z)
 g=model.matrix(~0+factor(codigo),z)
 r=qr.resid(qr(X),cbind(z[[y]],z[[x]]))
 v=r[,2];u=r[,1];xx=sum(v^2)
 stopifnot(xx>0)
 Y=g*as.numeric(u)
 H=qr.resid(qr(cbind(X,v)),Y)
 scores=crossprod(g,v*H);num=drop(crossprod(v,Y))
 set.seed(seed);weights=matrix(sample(c(-1,1),ncol(g)*9999,T),nrow=ncol(g))
 tstat=function(W)drop(num%*%W)/sqrt(colSums((scores%*%W)^2))
 t0=tstat(matrix(1,ncol(g),1))
 # La corrección de muestra pequeña es constante y se cancela en la comparación.
 stopifnot(abs(drop(crossprod(v,u))/xx-coef(feols(as.formula(paste(y,'~',x,'|codigo+anio')),z))[1])<1e-7)
 (1+sum(abs(tstat(weights))>=abs(t0)-1e-12))/10000
}
lin=function(b,y='captacion',x='presion',sc='Principal',seed=0){
 z=b[is.finite(get(y)) & is.finite(get(x))]
 m=feols(as.formula(paste(y,'~',x,'|codigo+anio')),z,vcov=~codigo,notes=F)
 u=z[obs(m)];ci=confint(m)
 data.table(escenario=sc,resultado=y,exposicion=x,pares=nrow(z),n=nobs(m),territorios=uniqueN(u$codigo),anios=uniqueN(u$anio),beta=coef(m)[1],ee=se(m)[1],li=as.numeric(ci[1]),ls=as.numeric(ci[2]),p=pvalue(m)[1],p_wild=if(seed>0)wild(u,y,x,seed) else NA_real_,r2_intra=as.numeric(r2(m,'wr2')))
}
ys=c('captacion','examen','contactos','diagnostico','tpi')
main=rbindlist(lapply(seq_along(ys),function(i)lin(d,ys[i],seed=13122026+i)))
main[,p_holm:=NA_real_];main[2:3,p_holm:=p.adjust(p,'holm')]
savecsv(main,'principal');print(main)
# Auditoría de la muestra
for(y in ys){
 d[, (paste0('muestra_',y)):=fifelse(!is.finite(get(y)) & !is.finite(presion),'Faltan ambos',fifelse(!is.finite(get(y)),'Sin resultado',fifelse(!is.finite(presion),'Sin exposición','Incluida')))]
 k=paste0('muestra_',y);d[get(k)=='Incluida',(k):=if(.N==1)'Único año' else 'Incluida',by=codigo]
 stopifnot(sum(d[[k]]=='Incluida')==main[resultado==y,n])
}
savecsv(d[,c('codigo','departamento','anio','incidencia','captacion','campos_en_revision',paste0('muestra_',ys)),with=F],'muestras')
sens=rbindlist(lapply(ys,function(y){
 rbindlist(c(list(lin(d,y),lin(d[!anio%in%2020:2021],y,sc='Sin 2020–2021'),lin(d[anio<2025],y,sc='Hasta 2024'),lin(d,y,'confirmada','Solo confirmados'),lin(d,y,'pico','Pico móvil 4 semanas'),lin(d[is.finite(presion)],y,'previa','Dengue del año anterior')),
 lapply(c('pico','previa'),function(k)lin(d[is.finite(get(k))],y,sc=paste('Contemporáneo en muestra',k))),
 list(s[,lin(.SD,y,sc=paste(.BY$version_tb,.BY$trat)),by=.(version_tb,trat=escenario)][,c('version_tb','trat'):=NULL])))
}))
savecsv(sens,'sensibilidad')
# Modelos de conteo, población como exposición y denominadores operativos en contraste
pois=function(z,y,den='poblacion',esc='Disponible'){
 z=z[is.finite(presion)&is.finite(get(y))&get(den)>0]
 z[,off:=log(get(den))]
 m=fepois(as.formula(paste(y,'~presion|codigo+anio')),data=z,offset=~off,vcov=~codigo,notes=FALSE)
 u=z[obs(m)];ci=exp(as.numeric(confint(m)))
 stopifnot(m$convStatus,all(is.finite(fitted(m))))
 data.table(resultado=y,denominador=den,escenario=esc,pares=nrow(z),n=nobs(m),territorios=uniqueN(u$codigo),ceros=sum(z[[y]]==0),descartadas=nrow(z)-nobs(m),converge=m$convStatus,razon=exp(coef(m)[1]),li=ci[1],ls=ci[2],p=pvalue(m)[1])
}
pp=rbindlist(c(lapply(c('sr_identificados','atenciones_mayores_15','baciloscopias_dx','casos_nuevos','sr_examinados','contactos_examinados','prueba_sensibilidad_rapida'),function(y)pois(d,y)),lapply(c('sr_identificados','atenciones_mayores_15'),function(y)pois(d[muestra_captacion=='Incluida'],y,esc='Muestra de captación')),list(pois(d,'sr_identificados','atenciones_mayores_15','Cociente de captación'))))
savecsv(pp,'conteos')
# Muestras comunes y contrastes por ventana de exposición
z=d[muestra_captacion=='Incluida']
peak=rbindlist(lapply(c(1,13,26,40),function(mn){
 h=z[is.finite(pico)&ventanas_validas>=mn]
 rbindlist(lapply(c('presion','pico'),function(k)lin(h,'captacion',k,paste('Al menos',mn,'ventanas'),seed=2412+mn)))
}))
savecsv(peak,'comparacion_picos')
loo=rbindlist(lapply(unique(z$departamento),function(nom)lin(z[departamento!=nom],sc=nom)))
savecsv(loo,'influencia')
# Modificación del efecto, centrada en mediana. Cuantiles evaluados en la muestra ajustada.
inter=rbindlist(lapply(c('enfermeria','hacinamiento_pre','pobreza_pre','obesidad_pre','delgadez_pre'),function(v){
 r=z[is.finite(get(v))];r=r[,.SD[rep(.N>1,.N)],by=codigo]
 q=as.numeric(quantile(r[[v]],c(.25,.50,.75)))
 r[,mod:=get(v)-q[2]]
 m=feols(captacion~presion*mod|codigo+anio,r,vcov=~codigo)
 m0=feols(captacion~presion|codigo+anio,r,vcov=~codigo)
 stopifnot(nobs(m)==nrow(r),length(coef(m))==3)
 G=uniqueN(r$codigo);L=cbind(1,0,q-q[2]);est=drop(L%*%coef(m))
 err=sqrt(diag(L%*%vcov(m)%*%t(L)))*qt(.975,G-1)
 data.table(modificador=v,n=nrow(r),territorios=G,desde=min(r$anio),hasta=max(r$anio),percentil=c(25,50,75),valor=q,pendiente=est,li=est-err,ls=est+err,beta_interaccion=unname(coef(m)[3]),p_interaccion=unname(pvalue(m)[3]),beta_sin_interaccion=unname(coef(m0)[1]),minimo=min(r[[v]]),maximo=max(r[[v]]),referenciales=if(v=='delgadez_pre')sum(r$calidad_delgadez_pre=='Referencial') else NA_integer_)
}))
savecsv(inter,'interacciones')
# Spline cúbico restringido, tres nodos y un término no lineal
kn=as.numeric(quantile(z$presion,c(.1,.5,.9)))
rcs=function(x){
 a=kn[1];b=kn[2];c=kn[3]
 (pmax(0,x-a)^3-(c-a)/(c-b)*pmax(0,x-b)^3+(b-a)/(c-b)*pmax(0,x-c)^3)/(c-a)^2
}
z[,curva:=rcs(presion)]
splinefit=function(g)feols(captacion~presion+curva|codigo+anio,g,vcov=~codigo)
fit=splinefit(z)
grid=seq(kn[1],kn[3],length.out=101)
L=cbind(grid-kn[2],rcs(grid)-rcs(kn[2]))
delta=drop(L%*%coef(fit));err=qt(.975,uniqueN(z$codigo)-1)*sqrt(pmax(0,diag(L%*%vcov(fit)%*%t(L))))
alt=sapply(unique(z$codigo),function(k)drop(L%*%coef(splinefit(z[codigo!=k]))))
curve=data.table(incidencia=2^grid-1,cambio=delta,li=delta-err,ls=delta+err,min_omision=apply(alt,1,min),max_omision=apply(alt,1,max),p_curvatura=unname(pvalue(fit)[2]),ref=2^kn[2]-1)
savecsv(curve,'curva')
savecsv(z[,.(codigo,departamento,anio,incidencia,captacion,presion)],'muestra_principal')
# Verificación independiente con matriz de indicadores completos
check=lm(captacion~presion+factor(codigo)+factor(anio),z)
stopifnot(abs(coef(check)[2]-main$beta[1])<1e-8,main$n[1]==144,nrow(loo)==21,all(loo$n<144))
capture.output(sessionInfo(),file='entorno.txt')
# Análisis posterior exploratorio en conteos
fams=c('sr_identificados','atenciones_mayores_15','baciloscopias_dx','casos_nuevos','sr_examinados','contactos_examinados','prueba_sensibilidad_rapida')
pp[,p_holm_7:=NA_real_];pp[escenario=='Disponible',p_holm_7:=p.adjust(p,'holm')]
savecsv(pp,'conteos')
more=c('casos_nuevos','contactos_examinados','prueba_sensibilidad_rapida','contactos_censados')
ps=rbindlist(lapply(more,function(y){
 h=d[is.finite(presion)&is.finite(get(y))]
 opts=list(Completo=d,Sin_pandemia=d[!anio%in%2020:2021],Hasta_2024=d[anio<2025],Confirmados=copy(d)[,presion:=confirmada],Ausencias_cero=copy(d)[,presion:=log2(1+1e5*casos_supone_cero/poblacion)])
 rbindlist(c(lapply(names(opts),function(i)pois(opts[[i]],y,esc=i)),lapply(unique(h$departamento),function(nom)pois(d[departamento!=nom],y,esc=paste0('Omitir ',nom)))))
}))
savecsv(ps,'robustez_conteos')
# Duración: solo semanas informadas y con referencia previa suficiente. Ventana circular ±2.
pre=w[anio<=2025,.(codigo,anio,se,casos)]
pre[,long:=max(se),by=anio]
duration=rbindlist(lapply(2018:2025,function(yr){
 now=pre[anio==yr];past=pre[anio<yr&is.finite(casos)]
 cuts=rbindlist(lapply(unique(now$se),function(j){
  past[pmin(abs(se-j),long-abs(se-j))<=2,.(se=j,nprev=.N,years=uniqueN(anio),p90=quantile(casos,.9)),by=codigo]
 }))
 u=merge(now,cuts,by=c('codigo','se'),all.x=T)
 u[,ok:=is.finite(casos)&is.finite(p90)&nprev>=12&years>=3]
 u[,.(semanas=.N,evaluables=sum(ok),excedencias=sum(ok & casos>p90,na.rm=T)),by=.(codigo,anio)]
}))
duration[evaluables==0,excedencias:=NA_integer_]
savecsv(duration,'soporte_duracion')
j=merge(d,duration,by=c('codigo','anio'));j[,bloques4:=excedencias/4]
print(j[,.(completas=sum(evaluables==semanas),con40=sum(evaluables>=40),con26=sum(evaluables>=26))])
dur=rbindlist(lapply(c(26,40),function(k){
 b=j[evaluables>=k&is.finite(presion)]
 rbind(lin(b,x='bloques4',sc=paste('Desde',k,'semanas')),lin(b,sc=paste('Desde',k,'semanas')))
}))
savecsv(dur,'duracion_exploratoria')
# Observado y ajustado en escala residual
z[,residuo_y:=resid(lm(captacion~factor(codigo)+factor(anio)))]
z[,residuo_x:=resid(lm(presion~factor(codigo)+factor(anio)))]
stopifnot(abs(sum(z$residuo_x*z$residuo_y)/sum(z$residuo_x^2)-main$beta[1])<1e-7)
savecsv(z[,.(codigo,departamento,anio,incidencia,captacion,presion,residuo_x,residuo_y)],'muestra_principal')
# Cobertura completa y comparabilidad entre volumen e intensidad
dd=rbindlist(lapply(list(j[evaluables>=26],j[evaluables>=40],j[evaluables==semanas]),function(t){
 f=if(min(t$evaluables)>=52)'Todas' else if(min(t$evaluables)>=40)'40 o más' else '26 o más'
 b=t[is.finite(captacion)&is.finite(presion)]
 b=b[,.SD[rep(.N>1,.N)],by=codigo]
 x=lin(b,x='bloques4',sc=f,seed=73615)
 m=feols(captacion~bloques4+presion|codigo+anio,b,vcov=~codigo)
 x[,':='(beta_con_incidencia=unname(coef(m)[1]),p_con_incidencia=unname(pvalue(m)[1]))]
 x
}))
savecsv(dd,'duracion_cobertura')
# Contraste secundario para separar volumen, captación y censos por caso
pt=rbind(pois(d,'contactos_censados','casos_nuevos','Contactos por caso nuevo'),pois(d,'contactos_examinados','contactos_censados','Examen entre censados'))
savecsv(pt,'contactos_por_caso')
