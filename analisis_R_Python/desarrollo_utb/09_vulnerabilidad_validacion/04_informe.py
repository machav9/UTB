import pandas as pd,numpy as np,hashlib,json,html
from pathlib import Path
O=Path(__file__).resolve().parent
def read(f):return pd.read_csv(O/(f+'.csv'),dtype={'codigo':str})
x=read('interacciones');s=read('validacion_resumen');met=read('metricas_por_corte');r=read('puestos_y_resultados');n=read('nbi_2015_2025');b=read('incertidumbre_auc')
def central(a):return a.query("variante=='semanal' and evento=='deterioro' and metodo=='MCDA'")
z=central(met);v=r.query("variante=='semanal'").copy()
assert len(v)==150 and len(x)==36 and len(n)==1925 and not n.duplicated(['codigo','anio','indicador']).any()
assert z[['vp','fp','vn','fn']].sum().tolist()==[15,13,29,20]
for t,g in v.groupby('corte'):
 q=g.dropna(subset=['puntaje','deterioro'])
 i=z[z.corte==t].iloc[0]
 assert i.vp==sum((q.puesto<=5)&(q.deterioro==1))
 assert abs(i.auc-(q.puntaje.rank()[q.deterioro==1].sum()-i.casos*(i.casos+1)/2)/i.casos/(i.n-i.casos))<1e-8
details=v[['codigo','departamento','corte','evaluacion','puntaje','puesto','puesto_dengue','faltantes','caidas','deterioro']].copy()
details['estado']=np.select([details.puesto.isna(),details.deterioro.isna(),details.puesto.le(5)&details.deterioro.eq(1),details.puesto.le(5),details.deterioro.eq(1)],['Sin puntaje','Sin verificación','Detectado','Alerta sin deterioro','No detectado'],'Sin alerta ni deterioro')
details.to_csv(O/'trazabilidad_25.csv',index=False,encoding='utf-8-sig')
def fmt(n,k=3):
 if isinstance(n,str):return html.escape(n)
 if pd.isna(n):return 'ND'
 return f'{n:.{k}f}'.replace('.',',')
def pct(v):return fmt(v*100,1)+' %'
def p(v):return '&lt;0,001' if v<.001 else fmt(v)
def table(h,rows):return '<div class="wrap"><table><thead><tr>'+''.join('<th>'+i+'</th>' for i in h.split('|'))+'</tr></thead><tbody>'+''.join('<tr>'+''.join('<td>'+str(i)+'</td>' for i in row)+'</tr>' for row in rows)+'</tbody></table></div>'
def interval(a,l,u):return fmt(a)+' ['+fmt(l)+' a '+fmt(u)+']'
labs={'NBI1':'Vivienda inadecuada','NBI2':'Hacinamiento','NBI3':'Sin servicios higiénicos','NBI4':'Inasistencia escolar','NBI5':'Dependencia económica','nbi':'NBI general','vivienda':'NBI de vivienda','delgadez':'Delgadez','obesidad':'Obesidad'}
act={'captacion':'Captación de SR','casos_nuevos':'Casos nuevos','contactos_censados':'Contactos censados','contactos_examinados':'Contactos examinados'}
h="""<!doctype html><html lang=es><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>UTB · Vulnerabilidad y validación</title><style>body{margin:0;background:#f1f5f6;color:#19394c;font:16px/1.55 system-ui}main,header div{margin:auto;max-width:1110px;padding:22px}header{background:#113b4b;color:white}header a{color:#aceadb}h1,h2{font-family:Georgia;line-height:1.18}h1{font-size:clamp(28px,4vw,46px)}h2{font-size:29px}section{background:white;border:1px solid #d6e3e4;padding:22px;border-radius:14px;margin-bottom:20px}aside{padding:16px;background:#e0f2ee;border-left:4px solid #08746d}small{display:block;color:#526979;margin:8px 0}.wrap{overflow:auto;max-height:580px}table{width:100%;border-spacing:0;font:14px/1.5 system-ui;font-variant-numeric:tabular-nums}th,td{text-align:right;white-space:nowrap;padding:8px;border-bottom:1px solid #dae6e8}th{background:#173e50;color:white;position:sticky;top:0}td:first-child,th:first-child{text-align:left}tr:nth-child(even){background:#f1f6f6}summary{font-weight:bold;cursor:pointer;color:#086d65;margin:15px 0}strong{color:#04695f}.track{position:relative;background:#e0eaea;height:14px;min-width:130px}.track i{display:block;height:14px;background:#0c8278}.track:after{content:"";position:absolute;left:50%;top:0;border-left:1px solid #19394c;height:100%}select{padding:8px;font:inherit} @media print{.wrap{max-height:none;overflow:visible}section{break-before:page}table{font-size:10px}td,th{padding:3px}}@media(max-width:650px){main,header div,section{padding:12px}}</style>
<header><div>PERÚ · UTB / 14 DIC 2026<h1>Vivienda, dengue y continuidad de TB</h1><p>Interacciones departamentales en 2018–2025 y evaluación de seis decisiones anuales reconstruidas con datos históricos.</p><a href="#mod">Modelos</a> · <a href="#val">Validación</a> · <a href="#dep">25 fichas</a> · <a href="#met">Métodos</a></div></header><main>
<section><h2>Decisión para el tablero</h2><aside><b>Mantener la matriz para ordenar necesidades de revisión y mostrar por separado el riesgo de deterioro.</b> Aún no hay base para presentar el puntaje como probabilidad de que disminuyan las actividades de TB. Revisar también a los territorios sin clasificación y fuera de los cinco primeros.</aside>
<p>De 35 deterioros verificables, 15 estuvieron entre los cinco primeros del año anterior y 20 quedaron fuera. El método apenas mejoró la discriminación frente a ordenar por dengue entre los mismos territorios. La estabilidad de los pesos en Monte Carlo responde a una pregunta distinta.</p></section>
<section id="mod"><h2>1 · ¿Cambia la asociación según la vivienda?</h2>
<p>Se reconstruyeron cinco componentes de necesidades básicas insatisfechas (NBI), su unión y la unión de las tres carencias habitacionales. Las 1.925 estimaciones de ENAHO cubren 25 territorios en 2015–2025. Para TB se usaron los valores del año previo. El agregado general tuvo CV ≤15 % en 268 de 275 observaciones y el habitacional en 261.</p>
<h3>Casos nuevos de TB registrados por población</h3><p>Para cada duplicación de 1 + incidencia de dengue, la asociación con los casos registrados fue más negativa en valores bajos de NBI. Con NBI general de 10,23 % se estimó una tasa 1,75 % menor. Con NBI de 24,38 % la estimación fue 1,64 % mayor y el intervalo incluyó ausencia de cambio. Estos son valores de la distribución de NBI, no grupos de personas.</p>"""
h+=table('Indicador previo|P25 (%)|Razón en P25 [IC 95 %]|P75 (%)|Razón en P75 [IC 95 %]|p Holm',[[labs[a.modificador],fmt(a.p25,2),interval(a.efecto25,a.li25,a.ls25),fmt(a.p75,2),interval(a.efecto75,a.li75,a.ls75),p(a.holm)] for a in x.query("actividad=='casos_nuevos'").itertuples()])
h+='''<small>El valor p se refiere a la interacción. Los intervalos de las pendientes son puntuales. P25 y P75 son percentiles de la muestra válida para cada modelo.</small>
<p><b>Interpretación.</b> No cabe concluir que la pobreza proteja contra el desplazamiento. Pueden variar la detección, la notificación o la cobertura de los servicios. Al separar el promedio territorial de sus fluctuaciones, la señal persiste para diferencias entre territorios. Ninguna de las tres interacciones con desviaciones anuales supera la corrección de Holm en ese análisis adicional.</p>
<p>Se observaron siete interacciones con p ajustado menor de 0,05 entre 36 contrastes. La de inasistencia escolar y captación tiene 143 de 144 valores referenciales o sin CV. El saneamiento tiene 78 de 153 en los conteos. No conviene recalibrar pesos a partir de estos coeficientes. No se detectó modificación concluyente por obesidad o delgadez.</p>'''
def modtable(g):
 return table('Actividad|Indicador|n|Calidad limitada|Interacción por 10 pp [IC 95 %]|p Holm',[[act[a.actividad],labs[a.modificador],a.n,a.referencial_o_sin_cv,interval(a.interaccion_10pp,a.li,a.ls),p(a.holm)] for a in g.itertuples()])
h+=modtable(x[x.holm<.05])+'<details><summary>Ver los 36 contrastes</summary>'+modtable(x)+'</details><small>En captación, interacción aditiva en SR por 100 atenciones. En los conteos es una razón de razones de tasas. Diez puntos porcentuales es una escala algebraica, no una variación observada para todos los indicadores.</small></section>'
h+='''<section id="val"><h2>2 · ¿Anticipa la matriz el deterioro del año siguiente?</h2>
<p>Se definió deterioro como caída en al menos dos de tres procesos respecto del año de corte: captación de sintomáticos respiratorios, examen de los identificados y examen de contactos. Se exigieron los tres pares. De 150 oportunidades territoriales, 81 obtuvieron puntaje y 77 tuvieron desenlace verificable. La evaluación abarca 19 territorios con al menos una observación utilizable.</p>
<p>Los cinco primeros lugares de cada corte se fijaron antes de verificar el desenlace. De 30 plazas, 28 se pudieron evaluar. La matriz detectó 15 casos de deterioro, produjo 13 alertas sin deterioro, dejó 20 deterioros fuera del grupo y clasificó 29 sin alerta ni deterioro.</p>'''
h+=table('Corte → evaluación|Puntaje|Verificados|Detectados / deterioros|VPP|AUC|0 ← 0,5 → 1',[[f'{i.corte} → {i.evaluacion}',i.clasificados,i.n,f'{i.vp} / {i.casos}',pct(i.vpp),fmt(i.auc),f'<div class="track"><i style="width:{100*i.auc}%"></i></div>'] for i in z.itertuples()])
h+='''<small>La línea marca AUC 0,5. Los denominadores reducidos hacen que cada resultado anual sea inestable. En 2024 → 2025 solo se comprobaron tres de los cinco primeros. El cierre de 2025 está pendiente.</small>
<h3>Comparación con dengue solo</h3>
<p>AUC promedio de 0,563 para la matriz y 0,537 para dengue. La diferencia de 0,026 tiene un intervalo de remuestreo de −0,086 a +0,123. No hay evidencia clara de ventaja. El valor predictivo positivo (VPP) fue 53,6 % frente a una frecuencia basal de 45,5 %. La correlación media de Spearman con la severidad fue −0,161. La matriz coincidió en 12 de 30 plazas con los cinco mayores deterioros relativos de cada corte, con empates en la frontera.</p>'''
variants={'semanal':'SE 44–47 y NBI','semanal_anterior':'Con hacinamiento en lugar de NBI','semanal_vivienda':'Con NBI de vivienda','semanal_sin_nutricion':'Sin nutrición','semanal_iguales':'Pesos iguales','semanal_rezago':'Insumos previos y SE 44–47','anual':'Dengue anual','rezago':'Insumos previos y dengue anual','estable':'Cinco dimensiones constantes'}
rows=[]
for k,l in variants.items():
 for meth in (['MCDA','Dengue'] if k in ['semanal','anual','semanal_rezago'] else ['MCDA']):
  i=s[(s.variante==k)&(s.metodo==meth)&(s.evento=='deterioro')&(s.periodo=='Todos')].iloc[0]
  rows.append([l if meth=='MCDA' else '↳ Solo dengue, misma muestra',i.n,pct(i.sensibilidad),pct(i.especificidad),pct(i.vpp),fmt(i.auc_media)])
h+=table('Escenario|n|Sensibilidad|Especificidad|VPP|AUC media',rows)
h+='''<p>El escenario que retrasa un año los insumos estructurales alcanza 0,630 con la ventana semanal, sobre 72 registros. Cambian los territorios elegibles y la disponibilidad de las dimensiones. Sería prematuro seleccionar este escenario por su mayor AUC.</p><h3>¿Importa cómo se define el deterioro?</h3>'''
ev={'deterioro':'Dos caídas frente al año anterior','deterioro_trienal':'Dos caídas frente a mediana trienal','deterioro_margen':'Dos caídas con margen mínimo','caida_captacion':'Cualquier caída de captación'}
h+=table('Definición|Cortes|n|Sensibilidad|VPP|AUC media',[[ev[i.evento],i.cortes_auc,i.n,pct(i.sensibilidad),pct(i.vpp),fmt(i.auc_media)] for i in s.query("metodo=='MCDA' and variante=='semanal' and periodo=='Todos'").itertuples()])
h+='''<small>En el escenario de márgenes se exigen descensos de al menos 0,1 SR por 100 atenciones o 1 punto porcentual en las coberturas. Son reglas de prueba. La mediana trienal incluye el corte y los dos años previos. El primer corte no dispone de tres años.</small></section>
<section id="dep"><h2>3 · Seguimiento territorial</h2><label>Departamento <select id="depSelect">'''
for code,g in v.groupby('codigo'):h+=f'<option value="{code}">{g.departamento.iloc[0]}</option>'
h+='</select></label>'
for code,g in details.groupby('codigo'):
 h+=f'<div class="ficha" id="d{code}" {"hidden" if code!="01" else ""}><h3>{g.departamento.iloc[0]}</h3>'
 h+=table('Corte|Puesto|Puntaje|Año evaluado|Procesos en caída|Clasificación',[[i.corte,fmt(i.puesto,0),fmt(i.puntaje,1),i.evaluacion,fmt(i.caidas,0),i.estado] for i in g.itertuples()])
 h+='<h3>Hogares con carencias (%)</h3>'
 nn=n[n.codigo==code].pivot(index='anio',columns='indicador',values='valor')
 h+=table('Año|NBI|Vivienda|NBI1|NBI2|NBI3|NBI4|NBI5',[[y]+[fmt(t[k],2)+(' *' if n.loc[(n.codigo==code)&(n.anio==y)&(n.indicador==k),'precision'].iloc[0]!='CV ≤ 15%' else '') for k in ['nbi','vivienda','NBI1','NBI2','NBI3','NBI4','NBI5']] for y,t in nn.iterrows()])+'</div>'
h+='''<small>* Referencial o sin CV. NBI1 vivienda inadecuada, NBI2 hacinamiento, NBI3 ausencia de servicios higiénicos, NBI4 inasistencia escolar, NBI5 dependencia económica alta. Vivienda combina las tres primeras sin sumar porcentajes. ND indica insuficiencia de datos. El puesto es relativo a los elegibles del corte.</small></section>
<section id="met"><h2>4 · Método y límites</h2>
<p><b>Fase 1.</b> ENAHO módulo 100 de cada año con FACTOR07, estratos y conglomerados. Compatibilidad comprobada frente a NBI y hacinamiento existentes y a las siete estimaciones de 2025. Modelos con efectos fijos de territorio y año, errores agrupados y referencia t con G−1 grados de libertad. Presión = log₂(1 + incidencia anual de dengue por 100.000). Regresión lineal para captación y Poisson con exposición poblacional para casos nuevos y contactos censados y examinados. Cada interacción se ajusta por separado, con ambos efectos principales. Holm sobre 36 pruebas exploratorias. Los errores de encuesta no se propagan al modelo.</p>
<p><b>Fase 2.</b> Reconstrucción histórica por año de referencia. No se dispone de cada versión publicada ni de sus fechas de emisión. La evaluación no certifica qué se sabía en tiempo real. La versión central usa SE 44–47 con cuatro registros semanales y componentes anuales del año de corte, que pudieron publicarse más tarde. Las variantes de rezago usan TB, personal y encuestas del año anterior y mantienen el denominador anual del dengue. Ninguna utiliza el resultado del año siguiente para ordenar territorios.</p>
<p>Se conservan los pesos 25, 15, 20, 15, 10, 5 y 10 sobre presión, carga, desempeño, capacidad, contexto social, nutrición y ambiente. Los percentiles se calculan entre elegibles en cada corte. Se exige información completa de indicadores activos. El componente CENEPRED de 2023 entra solo en el corte 2024 y se omite en las variantes de rezago y estable. Los pesos activos se renormalizan. La nutrición previa falta en el primer corte de rezago. Los años sin registro no se imputan como cero. Las series estrictas incorporan las alertas de la auditoría actual. Solo un corte permite reproducir las siete dimensiones. No se validaron pronósticos históricos de dengue por falta de emisiones archivadas.</p>
<p>El AUC compara pares con y sin deterioro dentro de cada año, y se promedian los cortes con ambos grupos a partes iguales. El resto de proporciones agrupa los conteos de los cortes. Para la incertidumbre se remuestrearon territorios completos 5.000 veces con semilla 14122026 y puntajes fijos. Se conservaron las 4.553 réplicas con ambas clases en los seis cortes. La severidad combina los rangos de las tres pérdidas entre territorios verificables. Se desempata por código. Existe posible regresión a la media porque el nivel de TB inicial contribuye al puntaje y a la diferencia posterior.</p>
<p><b>Uso recomendado.</b> Conservar la dimensión social por su relevancia para describir necesidades. No hay una ganancia predictiva demostrada por reemplazar hacinamiento por NBI. Antes de decidir nuevos pesos, registrar el corte, la versión y los resultados futuros para una evaluación prospectiva independiente.</p></section></main>
<script>document.getElementById('depSelect').onchange=function(){for(let e of document.querySelectorAll('.ficha'))e.hidden=e.id!='d'+this.value}</script></html>'''
assert h.count('class="ficha"')==25
(O/'Informe_UTB_fases_1_2.html').write_text(h)
files=list(O.parent.parent.glob('enaho/*/*01/*100.csv'))+[O.parent/'05_paneles'/(x+'.csv') for x in ['historico_tb','anual','semanal','ambiente']]+[O.parent/'08_multicriterio_nbi/vivienda_2025.csv']
(O/'fuentes.json').write_text(json.dumps({str(f.relative_to(O.parent.parent)):hashlib.sha256(f.read_bytes()).hexdigest() for f in files},indent=2))
