library(readxl)
library(jsonlite)
f=Sys.glob("../RRHH*")[1]
s=excel_sheets(f)
book=setNames(lapply(s,function(k) as.data.frame(read_excel(f,k,col_names=FALSE,col_types="text",.name_repair="unique_quiet"))),s)
write_json(book,"rrhh.json",dataframe="values",na="null")
p=read_excel(Sys.glob("../pronosticos*")[1],skip=1)
names(p)=c('year','month','week','dep','cases','low','high')
write_json(p,'pronostico.json')
