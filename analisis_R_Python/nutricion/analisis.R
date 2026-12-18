library(data.table)
setDTthreads(4)
source("nutricion/leer.R")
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
leer=function(f,cols){
 hdr=names(fread(f,nrows=0,encoding="Latin-1"))
 x=fread(f,select=hdr[match(cols,toupper(hdr))],encoding="Latin-1")
 setnames(x,toupper(names(x)));x[,(cols):=lapply(.SD,num),.SDcols=cols];x
}
out=list();audit=list()
for(y in 2015:2025){
 cat(y,"\n")
 f=list.files("sumarias",paste0("^sumaria-",y,".csv"),ignore.case=T,full.names=T,recursive=T)
 base=c("UBIGEO","ESTRATO","CONGLOME","FACTOR07")
 a=leer(f,c(base,"MIEPERHO","POBREZA","INGHOG2D","GASHOG2D","GRU11HD"))
 a[,':='(d=UBIGEO%/%10000,h=ESTRATO,u=CONGLOME,w=FACTOR07*MIEPERHO,pobreza=100*(POBREZA<=2),extrema=100*(POBREZA==1),ingreso_pc=INGHOG2D/12/MIEPERHO,gasto_pc=GASHOG2D/12/MIEPERHO,alimentos_pc=GRU11HD/12/MIEPERHO)]
 out[[length(out)+1]]=est(a,c("pobreza","extrema","ingreso_pc","gasto_pc","alimentos_pc"),"ENAHO Sumaria","FACTOR07 × MIEPERHO")
 f=list.files(paste0("enaho/",y),"-100.csv$",recursive=T,full.names=T,ignore.case=T)[1]
 k=leer(f,c(base,paste0("NBI",1:5),"P110","P111A","P1121"))
 k[,':='(d=UBIGEO%/%10000,h=ESTRATO,u=CONGLOME,w=FACTOR07,nbi=100*(NBI1+NBI2+NBI3+NBI4+NBI5>0),hacinamiento=100*NBI2,agua_red=100*(P110%in%1:3),desague_red=100*(P111A%in%1:2),electricidad=100*P1121)]
 k[is.na(P110),agua_red:=NA_real_];k[is.na(P111A),desague_red:=NA_real_]
 print(k[w>0,.(n=.N,nbi=mean(nbi,na.rm=T),luz=mean(electricidad,na.rm=T))])
 out[[length(out)+1]]=est(k[w>0],c("nbi","hacinamiento","agua_red","desague_red","electricidad"),"ENAHO 100","FACTOR07")
 s=readend(y,"csalud01");g=readend(y,"rech0")
 geo=unique(g[,.(u=num(HV001),d=num(HV024),h=num(HV022))])
 wt=grep("^PESO15",names(s),value=T)
 if(!length(wt))wt="sin peso"
 s[,':='(u=num(QHCLUSTER),kg=num(QS900),cm=num(QS901),edad=num(QS23),w=if(wt=="sin peso")1 else num(get(wt)))]
 s=geo[s,on="u"]
 s[,imc:=kg/(cm/100)^2]
 s[!edad%in%18:59|!between(kg,20,300)|!between(cm,100,230)|!between(imc,10,80),imc:=NA_real_]
 s[,':='(delgadez=100*(imc<18.5),normal=100*(imc>=18.5&imc<25),sobrepeso=100*(imc>=25&imc<30),obesidad=100*(imc>=30),exceso=100*(imc>=25))]
 audit[[as.character(y)]]=s[,.(anio=y,departamento=dep[d[1]],peso=wt,edad_elegible=sum(edad%in%18:59),mujeres_18_49=sum(QSSEXO==2 & edad%in%18:49,na.rm=T),medidas_18_49=sum(QSSEXO==2 & edad%in%18:49 & is.finite(imc),na.rm=T),medidos=sum(is.finite(imc)),analizados=sum(is.finite(imc)&w>0,na.rm=T),estratos=uniqueN(h)),by=d]
 print(colSums(audit[[as.character(y)]][,c(5,7,8,9)]))
 vars=c("imc","delgadez","normal","sobrepeso","obesidad","exceso")
 for(gr in if(y<2019)"Hombres" else c("Total","Hombres","Mujeres")){
   b=copy(s)
   if(gr!="Total") b[!QSSEXO%in%if(gr=="Hombres")1 else 2,(vars):=NA_real_]
   out[[length(out)+1]]=est(b,vars,paste("ENDES 18-59",gr),wt)
 }
}
p=rbindlist(out);setcolorder(p,c("anio","d","departamento","fuente","indicador","unidad","valor","ee","inf95","sup95","cv","precision","n","upm","peso","solo_muestra"))
setorder(p,d,fuente,indicador,anio)
fwrite(p,"nutricion/estimaciones.csv",bom=T)
fwrite(rbindlist(audit),"nutricion/cobertura.csv",bom=T)
