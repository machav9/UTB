library(data.table)
a=fread('../10_predictivo/predicciones.csv')[variante=='anual' & modelo%in%c('Procesos','MCDA')]
x=a[modelo=='Procesos']; y=a[modelo=='MCDA']
x[y,on=.(codigo,evaluacion),matriz:=i.puesto]
stopifnot(!anyNA(x$matriz),!anyDuplicated(x,by=c('codigo','evaluacion')))
for(t in 2023:2025){
 h=x[evaluacion<t & !is.na(evento)]
 stopifnot(max(h$evaluacion)<t,length(unique(h$evento))==2)
 b=uniroot(function(b)sum(plogis(qlogis(h$probabilidad)+b)-h$evento),c(-20,20),tol=1e-10)$root
 x[evaluacion==t,':='(intercepto=b,ajustada=plogis(qlogis(probabilidad)+b),n_previo=nrow(h))]
}
z=x[evaluacion>2022];fwrite(z,'predicciones.csv',bom=T)
v=z[!is.na(evento)]
stopifnot(all(v[,all(rank(-ajustada)==rank(-probabilidad)),by=evaluacion]$V1))
v=rbind(v,copy(v)[,evaluacion:=0L])
m=v[,.(n=.N,eventos=sum(evento),observada=mean(evento),original=mean(probabilidad),ajustada=mean(ajustada),brier_inicial=mean((probabilidad-evento)^2),brier_final=mean((ajustada-evento)^2)),by=evaluacion]
u=rbindlist(lapply(c(3,5,10),function(k)rbindlist(lapply(c('puesto','matriz'),function(s)v[,{
 sel=get(s)<=k; tp=sum(evento[sel])
 list(cupos=k,metodo=if(s=='puesto')'Procesos' else 'Matriz',verificados=sum(sel),aciertos=tp,falsas=sum(sel)-tp,omitidos=sum(evento)-tp,vpp=tp/sum(sel),sensibilidad=tp/sum(evento))
},by=evaluacion]))))
d=rbindlist(lapply(seq(.1,.8,.05),function(p)v[,{
 nb=function(sel)sum(sel*(evento-(1-evento)*p/(1-p)))/.N
 list(umbral=p,inicial=nb(probabilidad>=p),recalibrado=nb(ajustada>=p),todos=nb(TRUE),ninguno=0,alertas=sum(ajustada>=p))
},by=evaluacion]))
fwrite(m,'calibracion.csv');fwrite(u,'cupos.csv');fwrite(d,'beneficio.csv')
print(m);print(u[evaluacion==0]);print(d[evaluacion==0 & round(umbral,2)%in%c(.3,.4,.5,.6)])
