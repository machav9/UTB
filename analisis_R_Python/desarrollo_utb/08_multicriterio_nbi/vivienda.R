library(data.table)
setDTthreads(4)
num=function(x)as.numeric(chartr(",",".",as.character(x)))
dep=c("Amazonas","Áncash","Apurímac","Arequipa","Ayacucho","Cajamarca","Callao","Cusco","Huancavelica","Huánuco","Ica","Junín","La Libertad","Lambayeque","Lima","Loreto","Madre de Dios","Moquegua","Pasco","Piura","Puno","San Martín","Tacna","Tumbes","Ucayali")
est=function(b,vars,fuente,wt){
 stopifnot(!anyNA(b[,.(d,h,u)]),uniqueN(b$d)==25)
 b[,h:=paste(d,h)]
 frame=unique(b[,.(d,h,u)])
 stopifnot(nrow(frame)==uniqueN(b$u))
 rbindlist(lapply(vars,function(v){
 a=b[,.(d,h,u,w,x=get(v))][is.finite(x)&w>0&is.finite(w)]
 z=a[,.(n=.N,W=sum(w),valor=weighted.mean(x,w),upm=uniqueN(u)),by=d]
 a=z[a,on="d"]
 l=a[,.(t=sum(w*(x-valor))/W[1]),by=.(d,h,u)]
 l=l[frame,on=.(d,h,u)];l[is.na(t),t:=0]
 q=l[,.(V=.N*var(t),m=.N),by=.(d,h)]
 se=q[,.(ee=sqrt(sum(V,na.rm=T)*.N/sum(m>1)),solitarios=sum(m==1)),by=d]
 z=se[z,on="d"];z[,W:=NULL]
 z[,unidad:=if(v=="imc")"kg/m²" else if(endsWith(v,"_pc"))"S/ mes" else "%"]
 z[,real:=valor]
 if(wt=="sin peso")z[,c("valor","ee"):=list(NA_real_,NA_real_)]
 z[ee==0,ee:=NA_real_]
 z[,cv:=100*ee/abs(valor)];z[!is.finite(cv),cv:=NA_real_]
 z[,':='(inf95=valor-1.96*ee,sup95=valor+1.96*ee)]
 z[unidad=="%",':='(inf95=pmax(0,inf95),sup95=pmin(100,sup95))]
 z[,':='(anio=y,departamento=dep[d],indicador=v,fuente=fuente,peso=wt,solo_muestra=if(wt=="sin peso")real else NA_real_,precision=fcase(wt=="sin peso" & n>0,"Solo muestra",is.na(cv),"Sin CV",cv>15,"Referencial",default="CV ≤ 15%"))]
 z[,real:=NULL];z
 }))
}
y=2025
cols=c('UBIGEO','ESTRATO','CONGLOME','FACTOR07',paste0('NBI',1:5))
x=fread(Sys.glob('../../enaho/2025/*01/*100.csv')[1],select=cols,encoding='Latin-1')
x[,(cols):=lapply(.SD,num),.SDcols=cols]
x[,':='(d=UBIGEO%/%10000,h=ESTRATO,u=CONGLOME,w=FACTOR07,nbi=100*(NBI1+NBI2+NBI3+NBI4+NBI5>0),vivienda=100*(NBI1+NBI2+NBI3>0))]
vs=paste0('NBI',1:5);x[,(vs):=lapply(.SD,function(v)100*v),.SDcols=vs]
b=est(x[w>0],c('nbi','vivienda',vs),'ENAHO 100','FACTOR07')
stopifnot(nrow(b)==175)
fwrite(b,'vivienda_2025.csv',bom=TRUE)
