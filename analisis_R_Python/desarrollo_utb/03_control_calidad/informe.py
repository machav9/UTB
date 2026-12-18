from pathlib import Path
import csv,json,collections
O=Path(__file__).resolve().parent
with (O/'disponibilidad.csv').open(encoding='utf-8-sig') as h:head,*a=csv.reader(h)
a=[r for r in a if r[5]!='Sin contraste']
for y in range(2016,2026):a.append(['FGT · contraste previo','pobreza oficial','15','Lima',str(y),'Sin contraste','0','1','','Lima no figura en validacion.csv. Consultar ENAHO para su estimación.'])
a.sort(key=lambda r:(r[0],r[1],r[4],r[2]))
def save(f,h,x):
 with (O/(f+'.csv')).open('w',encoding='utf-8-sig') as t:
  w=csv.writer(t);w.writerow(h);w.writerows(x)
save('disponibilidad',head,a)
groups=collections.defaultdict(list)
for f,v,c,d,y,s,n,N,x,note in a:groups[f,v,y].append([c,d,s,n,N,x,note])
assert all(len(set(i[0] for i in g))==len(g)==25 for g in groups.values())
names=[r[1] for r in next(iter(groups.values()))]
save('matriz_25',['fuente','variable','anio']+names,[[*k,*[r[2] for r in g]] for k,g in groups.items()])
save('resumen',['fuente','variable','estado','celdas'],[[*k,n] for k,n in collections.Counter((r[0],r[1],r[5]) for r in a).items()])
m=[]
for i,d in enumerate(names):
 def get(f,v,y):return groups[f,v,str(y)][i][2]
 m.append([d,sum(get('Dengue histórico','casos C y P',y)=='Disponible' for y in range(2018,2026)),get('Dengue histórico','casos C y P',2026),get('Dengue previsto','casos',2027),*[get('TB derivada',k,2025) for k in ['captacion','examen_SR','contactos']],get('TB principal','poblacion',2025),get('RRHH','Enfermeros primer nivel',2026),get('Nutrición · ENAHO 100','hacinamiento',2025),get('Nutrición · ENDES 18-59 Total','delgadez',2025),get('CENEPRED','Inundación',2023),get('CENEPRED','Movimientos en masa',2023)])
assert sum(r[1] for r in m)==160 and sum(r[3]=='Disponible' for r in m)==19
save('cobertura_MCDA',['departamento','años_con_registros_2018_2025','observado_2026','pronostico_2027','captacion_2025','examen_2025','contactos_2025','poblacion_2025','enfermeria_oct_2026','hacinamiento_2025','delgadez_2025','inundacion_2023','movimientos_2023'],m)
html="""<!doctype html><html lang=es><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>UTB · Auditoría departamental</title>
<style>body{font:16px/1.5 system-ui;color:#163448;margin:3% auto;width:94%;max-width:1350px}h1,h2,b{color:#06655e}h1{margin:0}aside{display:flex;flex-wrap:wrap;gap:10px}aside div{background:#e7f3f2;padding:15px;flex:1;min-width:150px}strong{font-size:1.6em;display:block}summary{cursor:pointer;color:#07574c;font-weight:600}details{padding:12px 0}select,input,button{font:inherit;padding:7px;max-width:100%;margin:3px;border:1px solid #9daeb4;border-radius:5px}section{overflow:auto;max-height:60vh}table{font-size:14px;width:100%;border-spacing:0}td,th{padding:7px;border-bottom:1px solid #dce3e5;text-align:left}th{position:sticky;top:0;background:#173d52;color:white}tr:nth-child(even){background:#f3f7fa}small{color:#496275}.ok{color:#076052}.warn{color:#914211}.off{color:#534788}a{color:#005f78}</style>
<small>UTB / CONTROL DE CALIDAD · 13 DIC 2026</small><h1>Disponibilidad por departamento</h1>
<p>Auditoría de insumos para el análisis histórico y la priorización multicriterio. Los estados describen cobertura y alertas, sin asignar puntajes.</p>
<aside><div><strong>160 / 200</strong>Años-departamento con registros de dengue en 2018–2025</div><div><strong>19 / 19</strong>Departamentos modelados con 30 semanas de pronóstico</div><div><strong>46</strong>Alertas pendientes en la fuente de TB</div><div><strong>25 / 25</strong>Estimaciones de delgadez referenciales en 2025</div></aside>
<details open><summary>Decisiones para la matriz multicriterio</summary>
<p>Se mantienen los 25 territorios. Apurímac, Arequipa, Huancavelica, Moquegua, Puno y Tacna están fuera del pronóstico disponible por la suficiencia histórica requerida por los modelos, según el equipo. No se infirió un umbral de elegibilidad. Comparar puestos entre horizontes solo para territorios comunes con criterios completos.</p>
<p>En 2026 hay registros de dengue en 23 territorios hasta la SE 47. Huancavelica y Tacna no tienen filas. Las dos fuentes coinciden en 1.236 grupos por departamento, semana y tipo C/P. No se verificó identidad individual. Los 570 pronósticos tienen límites ordenados. Falta confirmar vigencia de la emisión.</p></details>
<details><summary>Lectura, limitaciones y controles</summary>
<p>Unidad de consulta por fuente, variable, departamento y año dentro de la ventana de cada serie. El año 0 identifica al directorio sin corte verificado. La vista inicia en el pronóstico de 2027. Restablecer muestra todo. En series repetidas se cuentan semanas, días o registros presentes sobre las unidades del archivo. El calendario observado no prueba que no falten periodos enteros. En dengue observado se indica presencia anual de registros y semanas con casos, sin imputar ceros.</p>
<p>Disponible significa presencia en el archivo. Parcial señala celdas ausentes. En series semanales y directorios se presenta cobertura, sin inventar un valor anual. Fuera del modelo no tiene denominador. Solo muestra indica ausencia de ponderación. Referencial indica CV mayor al 15 %. El control de FGT proviene de la validación previa, sin Lima.</p>
<p>TB 2025 tiene cierre pendiente incluso donde figura Revisar. Las 50 celdas vacías corresponden a éxito y abandono. La revisión de TB incluye cuatro cocientes con denominadores positivos. Las alertas de TB-DM de 2019 quedan pendientes. El directorio contiene 33.779 registros y faltan 13.322 valores en cada coordenada. No mide oferta efectiva.</p>
<p>Falta humedad relativa en las SE 19 a 22 de 2025 en las 26 series geográficas. El clima histórico separa Lima Metropolitana. Se cuentan las dos series sin promediarlas. Validar las escalas de temperatura del pronóstico antes de usarlo. La precipitación diaria departamental tiene 25 vacíos. CENEPRED usa población tabulada de centros poblados, con revisión pendiente de datos de población o niveles ausentes. Las encuestas se revisaron mediante estimaciones procesadas, sin recalcular microdatos.</p></details>
<a href="cobertura_MCDA.csv">Cobertura multicriterio</a> · <a href="matriz_25.csv">Matriz de 25 columnas</a> · <a href="disponibilidad.csv">Detalle</a> · <a href="alertas_TB.csv">Alertas TB</a>
<h2>Explorar variables</h2><div id="controls"></div><p id="info"></p><section><table><thead><tr><th>Fuente<th>Variable<th>Departamento<th>Año<th>Estado<th>Presentes / esperados<th>Valor anual o corte<th>Detalle</thead><tbody id="body"></tbody></table></section>
<script>const data=DATA,el=id=>document.getElementById(id),controls=el('controls'),filters=[];
for(const [i,label] of [[0,'Todas las fuentes'],[3,'25 territorios'],[4,'Todos los años'],[5,'Todos los estados']]){
let s=document.createElement('select');s.setAttribute('aria-label',label);s.add(new Option(label,''));for(let x of [...new Set(data.map(r=>r[i]))].sort())s.add(new Option(x==='0'?'Sin fecha':x,x));s.onchange=render;controls.append(s);filters.push([i,s])}
let q=document.createElement('input');q.placeholder='Buscar variable';q.oninput=render;controls.append(q);let reset=document.createElement('button');reset.textContent='Restablecer';controls.append(reset);reset.onclick=()=>{filters.forEach(([,s])=>s.value='');q.value='';render()};
let norm=x=>x.normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase()
function render(page=0){if(typeof page!='number')page=0;let a=data.filter(r=>filters.every(([i,s])=>!s.value||r[i]==s.value)&&norm(r[1]).includes(norm(q.value))),info=el('info');info.textContent=a.length+' celdas · página '+(page+1)+' de '+Math.max(1,Math.ceil(a.length/100))+' ';for(let j of [-1,1]){let b=document.createElement('button');b.textContent=j<0?'Anterior':'Siguiente';b.disabled=j<0?!page:(page+1)*100>=a.length;b.onclick=()=>render(page+j);info.append(b)}let t=el('body');t.replaceChildren();t.parentNode.parentNode.scrollTop=0;for(let [f,v,c,d,y,s,n,N,x,k] of a.slice(page*100,page*100+100)){let row=t.insertRow();for(let z of [f,v,d,y=='0'?'S/F':y,s,N=='0'?'—':n+' / '+N,x===''?'—':Number(x).toLocaleString('es-PE',{maximumFractionDigits:4}),k])row.insertCell().textContent=z;row.cells[4].className=s=='Disponible'?'ok':s=='Fuera del modelo'?'off':'warn'}}
filters[0][1].value='Dengue previsto';filters[2][1].value='2027';q.value='casos';render()</script></html>"""
(O/'Auditoria.html').write_text(html.replace('DATA',json.dumps(a,ensure_ascii=False,separators=(',',':')).replace('</','<\\/')))
print(len(a),len(groups),len(set(k[:2] for k in groups)))
