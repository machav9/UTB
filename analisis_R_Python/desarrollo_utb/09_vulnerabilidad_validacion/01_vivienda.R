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
vs=paste0('NBI',1:5)
cols=c('UBIGEO','ESTRATO','CONGLOME','FACTOR07',vs)
l=list();aud=list()
for(y in 2015:2025){
 f=list.files(paste0('../../enaho/',y),pattern='-100.csv$',ignore.case=T,recursive=T,full.names=T)
 stopifnot(length(f)==1)
 hdr=names(fread(f,nrows=0,encoding='Latin-1'))
 x=fread(f,select=hdr[match(cols,toupper(hdr))],encoding='Latin-1')
 setnames(x,toupper(names(x)))
 x[,(cols):=lapply(.SD,num),.SDcols=cols]
 x[,':='(d=UBIGEO%/%10000,h=ESTRATO,u=CONGLOME,w=FACTOR07,nbi=100*(NBI1+NBI2+NBI3+NBI4+NBI5>0),vivienda=100*(NBI1+NBI2+NBI3>0))]
 stopifnot(all(unlist(x[w>0,..vs])%in%c(0,1,NA)))
 aud[[as.character(y)]]=x[,.(anio=y,leidos=.N,peso_valido=sum(is.finite(w)&w>0),con_nbi=sum(w>0&is.finite(nbi),na.rm=T))]
 x[,(vs):=lapply(.SD,function(v)100*v),.SDcols=vs]
 l[[as.character(y)]]=est(x[w>0],c('nbi','vivienda',vs),'ENAHO 100','FACTOR07')
}
b=rbindlist(l);setnames(b,'d','codigo')
a=fread('../05_paneles/anual.csv')[anio>=2015&anio<=2025]
mat=dcast(b,codigo+anio~indicador,value.var='valor')
setorder(a,codigo,anio)
stopifnot(nrow(b)==1925,nrow(mat)==275,all(mat$nbi>=mat$vivienda-1e-8),max(abs(mat$nbi-a$nbi))<1e-6,max(abs(mat$NBI2-a$hacinamiento))<1e-6)
t=merge(b[anio==2025],fread('../08_multicriterio_nbi/vivienda_2025.csv'),by.x=c('codigo','indicador'),by.y=c('d','indicador'))
stopifnot(nrow(t)==175,max(abs(t$valor.x-t$valor.y))<1e-7)
fwrite(b[,codigo:=sprintf('%02d',codigo)],'nbi_2015_2025.csv',bom=T)
fwrite(rbindlist(aud),'control_enaho.csv',bom=T)
print(b[, .N, by=.(indicador,precision)])
