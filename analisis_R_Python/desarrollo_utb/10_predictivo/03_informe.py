import numpy as np,pandas as pd
from pathlib import Path
def read(s):return pd.read_csv(s+'.csv')
p=read('predicciones')
a=p.query("variante=='anual'").dropna(subset=['evento'])
codes,idx=np.unique(a.codigo,return_inverse=True)
weights=np.random.default_rng(1412).multinomial(len(codes),np.ones(len(codes))/len(codes),5000)
def bootstrap(name):
 d=a[a.modelo==name].sort_values(['evaluacion','codigo'])
 w=weights[:,np.searchsorted(codes,d.codigo)]
 loss=w@((d.probabilidad-d.evento).values**2)/w.sum(1)
 out=[]
 for year in range(2022,2026):
  x=d[d.evaluacion==year]
  u=x[x.evento==1];v=x[x.evento==0]
  A=weights[:,np.searchsorted(codes,u.codigo)]
  B=weights[:,np.searchsorted(codes,v.codigo)]
  delta=u.orden.values[:,None]-v.orden.values
  den=A.sum(1)*B.sum(1)
  out.append(((A@((delta>0)+.5*(delta==0)))*B).sum(1)/np.where(den,den,np.nan))
 return np.mean(out,axis=0),loss
rows=[]
for model in ['Procesos','Ridge']:
 for ref in ['MCDA','Dengue','Base']:
  for metric,x,y in zip(['AUC','Brier'],bootstrap(model),bootstrap(ref)):
   rows.append([model,ref,metric,np.isfinite(x-y).sum(),*np.nanpercentile(x-y,[2.5,97.5])])
boot=pd.DataFrame(rows,columns='Modelo Referencia Métrica Réplicas P2.5 P97.5'.split())
boot.to_csv('incertidumbre.csv',index=False)
print(boot.head(2))
def table(d,names):
 d=d.copy();d.columns=names.split()
 return '<div>'+d.to_html(index=False,border=0,float_format=lambda x:f'{x:.3f}'.replace('.',','))+'</div>'
h="""<!doctype html><html lang=es><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>UTB | Predicción departamental</title>
<style>body{max-width:970px;margin:auto;padding:4%;color:#153450;font:17px/1.5 system-ui}h1,h2{line-height:1.15}h2{margin-top:2em}strong,h2{color:#006b68}section{padding:18px;background:#e2f5ee;border-left:5px solid teal}div{overflow:auto}table{width:100%;font-size:14px;border-collapse:collapse;text-align:right}th,td{padding:7px;text-align:right}tr:nth-child(even){background:#edf4fa}th{background:#153450;color:white}svg{width:24%;min-width:190px}article{break-inside:avoid}small{color:#456}</style>
<strong>UTB &nbsp; / &nbsp; FASE 10 &nbsp; / &nbsp; VALIDACIÓN TEMPORAL 2022–2025</strong>
<h1>¿Dónde podrían deteriorarse las actividades de TB al año siguiente?</h1>
<section><b>Conservar la matriz para priorizar y evaluar en paralelo el índice de procesos.</b> Entre 82 predicciones anuales se verificaron 77 y hubo 31 deterioros. El índice ordenó mejor en promedio, pero en 2024 su AUC fue 0,512. Estimó un riesgo medio de 59,4 % frente al 40,3 % observado. No utilizar estas probabilidades como umbrales de intervención.</section>
<p>El evento exige que disminuyan al menos dos indicadores respecto al año previo entre captación de sintomáticos respiratorios, porcentaje examinado y porcentaje de contactos examinados. Cualquier caída cuenta. Un nivel inicial alto deja más margen para caer y puede producir regresión a la media. Una caída no implica bajo desempeño absoluto ni demuestra desplazamiento causado por dengue.</p>
<h2>Comparación sobre los mismos departamentos</h2>
<p>La AUC mide la capacidad de ordenar los casos por encima de los demás. La precisión promedio (AP) resume la curva precisión–sensibilidad. Ambas promedian cuatro años con igual peso. El Brier mide el error cuadrático de las probabilidades en todos los registros verificados, donde menor es mejor.</p>"""
r=read('comparacion')
for mode,title in [('anual','Presión anual de dengue'),('semanal','Sensibilidad con dengue de las semanas 44 a 47')]:
 h+='<h3>'+title+'</h3>'+table(r[(r.variante==mode)&(r.periodo=='Completa')].sort_values('auc_media',ascending=False).iloc[:,[1,3,4,5,6,7,8,9]],'Modelo N Eventos AUC AP Brier Estimado Observado')
h+="""<p><b>Procesos</b> usa un índice de los tres indicadores de TB. <b>Ridge</b> añade log₂(1 + incidencia de dengue por 100 000). <b>Cuatro</b> incorpora los tres indicadores por separado y dengue. Suave y Fuerte cambian la penalización de Ridge de 0,1 a 0,025 y 0,4. Base usa la frecuencia del entrenamiento. MCDA corresponde a la matriz ampliada de la fase 9, con NBI en el componente social. La disponibilidad difiere entre variantes, por lo que sus cifras no son directamente comparables.</p>
<p>Para MCDA y Dengue se preservó el orden original. Para estimar probabilidades se ajustó una logística con pendiente no negativa, que puede dar una probabilidad constante. Así se explica que dengue pueda ordenar territorios y obtener el mismo Brier que Base.</p>
<h2>Estabilidad del modelo Procesos · anual</h2>"""
m=read('por_anio')
h+=table(m.query("modelo=='Procesos' and variante=='anual'").iloc[:,2:],'Año Entrenamiento Predichos Verificados Eventos Observado Estimado AUC AP Brier')
h+='<p>Al excluir 2025 por su cierre pendiente, la AUC media fue 0,696. En 2022 el entrenamiento solo incluía 2020 y 2021, con 23 eventos en 30 observaciones. La escasez de casos de una clase generó advertencias de ajuste en el primer corte de ambas variantes.</p>'
c=read('curvas')
colors=dict(Procesos='#008576',Ridge='#c45312',MCDA='#5438ac',Dengue='#527894')
for pr in [False,True]:
 h+='<article><h3>'+('Precisión frente a sensibilidad' if pr else 'ROC · sensibilidad frente a tasa de falsos positivos')+'</h3>'+''.join(f'<b style="color:{color}">━ {model}　</b>' for model,color in colors.items())+'<br>'
 for y in range(2022,2026):
  h+=f'<svg viewBox="0 0 205 220"><text x="85" y="17">{y}</text><path d="M25 30V190H185" stroke="#678" fill="none"/><text x="8" y="40">1</text><text x="12" y="205">0</text><text x="178" y="205">1</text>'
  base=m.query("anio==@y and modelo=='Procesos' and variante=='anual'").frecuencia.iloc[0]
  h+=f'<path d="M25 {190-160*base if pr else 190}H185" stroke="#aaa" stroke-dasharray="4 4"/>' if pr else '<path d="M25 190L185 30" stroke="#aaa" stroke-dasharray="4 4"/>'
  for model,color in colors.items():
   t=c.query("variante=='anual' and modelo==@model and anio==@y")
   path='M25 '+('30' if pr else '190')
   for l in list(t.itertuples())[1:]:
    path+=f'V{190-160*l.precision}H{25+160*l.sensibilidad}' if pr else f'L{25+160*l.fpr} {190-160*l.sensibilidad}'
   h+=f'<path d="{path}" fill="none" stroke="{color}" stroke-width="2" opacity=".83"/>'
  h+='</svg>'
 h+='</article>'
h+='<h2>Calibración de Procesos</h2>'+table(read('calibracion').query("variante=='anual' and modelo=='Procesos'").iloc[:,2:],'Intervalo N Estimado Observado')
h+='<h2>Selección de cinco departamentos cada año</h2><p>Se asignaron los puestos antes de verificar el desenlace. Las selecciones sin seguimiento quedan fuera del valor predictivo positivo (VPP). Procesos identificó un evento más que MCDA entre las selecciones verificables.</p>'+table(read('top_resumen').query("variante=='anual' and k==5").iloc[:,[1,4,5,6,8,9]],'Modelo Verificados Aciertos Eventos Sensibilidad VPP')
h+='<h2>Incertidumbre de las diferencias</h2><p>Modelo menos referencia. Los límites percentiles del 95 % proceden de 5 000 remuestreos pareados por departamento, conservando todos sus años y las predicciones fijas. Se excluyen del cálculo de AUC réplicas con un año sin ambas clases. Los intervalos no incorporan la incertidumbre de volver a entrenar o seleccionar el modelo.</p>'+table(boot,'Modelo Referencia Métrica Réplicas Inferior Superior')
h+='<h2>Alcance</h2><p>Los resultados son retrospectivos y se restringen a territorios con matriz calculable. Las fuentes reconstruidas pueden contener revisiones posteriores al corte. La selección de Procesos es exploratoria. Antes de incorporarlo al dashboard como alerta, congelar la especificación, verificar el cierre de 2025 y evaluar un nuevo año independiente. No se imputaron pronósticos de dengue ni se emitieron alertas para 2026.</p></html>'
Path('informe.html').write_text(h,encoding='utf8')
