readend=function(y,p){
 f=list.files(paste0('endes/',y),pattern=paste0('^',p,'.*\\.(dbf|csv)$'),ignore.case=T,recursive=T,full.names=T)[1]
 x=if(y<2020) as.data.table(foreign::read.dbf(f)) else fread(f,encoding='Latin-1')
 setnames(x,toupper(names(x)));x}
