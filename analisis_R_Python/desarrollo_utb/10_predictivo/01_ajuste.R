suppressPackageStartupMessages({library(data.table);library(glmnet)})
setDTthreads(1)
d=fread('../05_paneles/historico_tb.csv')
v=fread('../09_vulnerabilidad_validacion/puestos_y_resultados.csv')
k=c('captacion','examen','contactos')
b=d[,.(codigo,corte=anio,captacion,examen,contactos,incidencia)]
future=d[,.(codigo,corte=anio-1,cap1=captacion,exa1=examen,con1=contactos)]
res=list();pars=list();i=0L
for(mode in c('anual','semanal')){
 a=merge(v[variante==mode],b,by=c('codigo','corte'))
 a=merge(a,future,by=c('codigo','corte'))
 a[,evento:=as.integer(((cap1<captacion)+(exa1<examen)+(con1<contactos))>=2)]
 stopifnot(nrow(a)==150,identical(is.na(a$evento),is.na(a$deterioro)),all(a$evento==a$deterioro,na.rm=T))
 a=a[is.finite(puntaje)]
 if(mode=='anual')stopifnot(max(abs(a$presion-a$incidencia))<1e-6)
 a[,log_dengue:=log2(1+presion)]
 for(y in 2022:2025){
 train=a[evaluacion<y&is.finite(evento)]
 test=a[evaluacion==y]
 stopifnot(max(train$evaluacion)<=min(test$corte),length(unique(train$evento))==2)
 m=length(train$evento)
 z=function(x){(x-mean(x[1:m]))/sd(x[1:m])}
 both=rbind(train,test)
 mat=both[,lapply(.SD,z),.SDcols=c(k,'log_dengue','puntaje')]
 mat[,procesos:=z((captacion+examen+contactos)/3)]
 spec=list(Ridge=c('log_dengue','procesos'),Procesos='procesos',Dengue='log_dengue',MCDA='puntaje',Cuatro=c('log_dengue',k),Suave=c('log_dengue','procesos'),Fuerte=c('log_dengue','procesos'),Base=character())
 for(nom in names(spec)){
  xx=spec[[nom]];lam=switch(nom,Suave=.025,Fuerte=.4,.1)
  i=i+1L;target=train$evento
  if(nom=='Base'){pred=rep(mean(target),nrow(test))}else{
   X=as.matrix(mat[,..xx]);if(ncol(X)==1)X=cbind(X,nulo=0)
   fit=glmnet(X[1:m,,drop=F],target,alpha=0,family='binomial',lambda=lam,standardize=F,control=list(thresh=1e-12),lower.limits=if(nom%in%c('MCDA','Dengue'))0 else -Inf)
   stopifnot(fit$jerr==0)
   pred=drop(predict(fit,X[-(1:m),,drop=F],type='response'))
   cf=as.matrix(coef(fit))
   pars[[i]]=data.table(variante=mode,anio=y,modelo=nom,lambda=lam,termino=rownames(cf),coeficiente=cf[,1])[termino!='nulo']
  }
  r=test[,.(codigo,departamento,corte,evaluacion,evento,presion,puntaje)]
  r[,':='(variante=mode,modelo=nom,entrenamiento=m,eventos_entrenamiento=sum(target),probabilidad=pred)]
  r[,orden:=switch(nom,MCDA=puntaje,Dengue=presion,probabilidad)]
  setorder(r,-orden,codigo)
  r[,puesto:=if(nom=='Base')NA_integer_ else seq_len(.N)]
  res[[i]]=r
 }
 }
}
out=rbindlist(res);stopifnot(all(out$probabilidad>0&out$probabilidad<1),!anyDuplicated(out,by=c('variante','modelo','codigo','evaluacion')))
out[,codigo:=sprintf('%02d',codigo)]
fwrite(out,'predicciones.csv',bom=T)
fwrite(rbindlist(pars),'coeficientes.csv',bom=T)
capture.output(sessionInfo(),file='entorno.txt')
if(!is.null(warnings()))print(warnings())
