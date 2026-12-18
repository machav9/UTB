import csv,json,collections,pathlib
root=pathlib.Path(__file__).parent
rows=list(csv.DictReader((root/'estimaciones.csv').open(encoding='utf-8-sig')))
groups=collections.defaultdict(dict)
for r in rows:
 k=r['fuente']+' · '+r['indicador']
 groups[k].setdefault(r['departamento'],{})[r['anio']]=[round(float(r[f]),4) if r[f] else None for f in ['valor','inf95','sup95','cv','n','solo_muestra']]
with (root/'cambios.csv').open('w',encoding='utf-8-sig') as f:
 w=csv.writer(f);w.writerow(['serie','departamento','desde','hasta','inicial','final','cambio','unidad','cv_inicial','cv_final'])
 for k,g in groups.items():
  for d,a in g.items():
   t=next(y for y in a if a[y][0]!=None);x=a[t];z=a['2025']
   w.writerow([k,d,t,2025,x[0],z[0],round(z[0]-x[0],4),'S/ mes' if k.endswith('_pc') else 'kg/m²' if k.endswith('imc') else 'pp',x[3],z[3]])
   if k.endswith('Total · obesidad') and z[0]<x[0]:print(d,x,z)
html='''<!doctype html><html lang=es><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>Nutrición y condiciones de vida | Perú</title>
<style>body{margin:4% auto;padding:0 3%;max-width:1280px;background:#f4f6f5;color:#153345;font:16px/1.55 system-ui}h1{font-size:clamp(28px,4vw,48px);letter-spacing:-.04em;margin:8px 0}strong,small{color:#00685f}section,details{background:white;padding:20px;margin:20px 0;border-radius:12px}select{font:inherit;color:inherit;padding:8px;border:1px solid #aabebb;border-radius:6px;max-width:100%}table{border-collapse:collapse;width:100%;font:14px system-ui;font-variant-numeric:tabular-nums}th,td{text-align:right;white-space:nowrap;border-bottom:1px solid #e2eaea;padding:8px}th:first-child,td:first-child{text-align:left;position:sticky;left:0;background:white}tr:hover td{background:#e4f6f5}th{color:#14655e}summary{cursor:pointer;font-weight:bold}a{color:#016a78}.ref{color:#9a4b00;background:#fff3dd}.m{color:#647382;font-style:italic}p{max-width:95ch}#box{overflow:auto}h2{font-size:21px}</style>
<small>PERÚ &nbsp; / &nbsp; ENDES + ENAHO &nbsp; / &nbsp; 2015–2025</small>
<h1>Nutrición y condiciones de vida</h1>
<p>En 2025, la obesidad estimada en adultos de 18 a 59 años osciló entre <strong>18,7 % en Huancavelica y 44,3 % en Moquegua</strong>. Entre 2019 y 2025 aumentó en 24 de 25 territorios. Tumbes registró el mayor aumento observado, de 26,5 % a 39,3 %.</p>
<p>Entre 2015 y 2025, el porcentaje de hogares con al menos una necesidad básica insatisfecha bajó en 24 territorios, mientras la pobreza monetaria subió en 12. En el Callao, esta última pasó de 11,5 % a 32,1 %. Los cambios son descriptivos y no implican significación estadística ni causalidad.</p>
<section><label>Serie <select id="serie"></select></label> <label>Detalle <select id="year"></select></label> <label>Mostrar <select id="modo"><option>Estimación</option><option>CV (%)</option><option>n sin ponderar</option></select></label>
<p id=nota></p><div id=box></div>
<p>El intervalo, el CV y n de la derecha corresponden al año seleccionado. Δ compara 2025 con el primer año ponderado de la serie. Los porcentajes cambian en puntos porcentuales. Selecciona una cifra o pasa el cursor para consultar su detalle.</p>
<small id=detalle></small></section>
<details open><summary>Cómo interpretar las series</summary>
<p><b>ENDES.</b> CSALUD01 y RECH0. Se calculó el IMC con QS900 en kg y QS901 en cm para edades de 18 a 59 años (QS23). Delgadez &lt;18,5, normal de 18,5 a menos de 25, sobrepeso de 25 a menos de 30, obesidad ≥30 y exceso ≥25. Se aceptaron 20–300 kg, 100–230 cm e IMC 10–80 como filtros de plausibilidad. Prevalencias crudas, sin exclusión verificada de gestantes ni estandarización etaria. No equivalen al indicador oficial de 15 años a más. <a href="https://www.who.int/data/nutrition/nlis/info/malnutrition-in-women">Criterios de IMC de la OMS</a>.</p>
<p>En 2015 solo se recuperaron dos mediciones válidas de mujeres de 18–49 años y ninguna en 2016–2018 en este módulo. Por eso las series femenina y conjunta comienzan en 2019. Para hombres, 2015, 2016 y 2018 son únicamente descripciones muestrales. No se sustituyó el peso individual por el del hogar. No se localizaron módulos con los datos necesarios para anemia y antropometría infantil (RECH6 o equivalente).</p>
<p><b>2020.</b> De 25 509 registros con edad elegible, 17 514 tuvieron IMC válido (68,7 %), frente a 26 337 de 26 479 en 2019 (99,5 %). La pandemia modificó el trabajo de campo en <a href="https://proyectos.inei.gob.pe/iinei/srienaho/Descarga/DocumentosMetodologicos/2023-5/ManualAntropometrista.pdf#page=18">ENDES</a> y <a href="https://proyectos.inei.gob.pe/iinei/srienaho/Descarga/DocumentosMetodologicos/2020-55/6_Calidad-ENAHO.pdf#page=5">ENAHO</a>. Interpretar ese año por separado. Un CV pequeño no corrige sesgos de cobertura.</p>
<p><b>ENAHO Sumaria.</b> Personas, ponderación FACTOR07 × MIEPERHO. Pobreza total incluye extrema (POBREZA 1 y 2), extrema solo 1. Ingreso, gasto y componente de gasto alimentario GRU11HD corresponden a INGHOG2D, GASHOG2D y GRU11HD divididos entre 12 y miembros. Soles mensuales per cápita de cada año, sin ajuste interanual de inflación. GRU11HD excluye otros componentes como autoconsumo y no mide ingesta ni déficit calórico.</p>
<p><b>ENAHO 100.</b> Hogares con FACTOR07 positivo y dato válido. Al menos una NBI entre cinco, hacinamiento NBI2, agua de red incluyendo pilón (P110 1–3), desagüe por red (P111A 1–2) y alumbrado eléctrico (P1121). Se agruparon las categorías de red comunes pese a cambios en las demás opciones. No se evalúa continuidad o potabilidad.</p>
</details>
<details><summary>Precisión, verificación y reproducción</summary>
<p>25 territorios según HV024 o los dos primeros dígitos del UBIGEO, con Lima completa y Callao separado. Sin enlace de personas entre encuestas. En ENDES se vinculó QHCLUSTER con HV001 y se usó PESO15_AMA o PESO15_AMAS. HV022 pasó de 3 códigos en 2015–2017 a 248 en 2018–2020 y 240 desde 2021. ENAHO usa CONGLOME y ESTRATO. Estratos anidados en departamento.</p>
<p>Media ponderada sobre datos válidos. Varianza aproximada por linealización de Taylor, sumando por conglomerado los residuos ponderados divididos por la suma de pesos del dominio. Se incluyen conglomerados con contribución cero, sin corrección por población finita. Se imputa la varianza media de los demás estratos del departamento a estratos con una sola unidad. IC de Wald al 95 %, limitado a 0–100 en porcentajes. CV = 100 × EE / |estimación|. Se omite si la estimación o la varianza es cero. Umbral de alerta de 15 % aplicado a ambas encuestas como criterio analítico. No se estimó la covarianza entre años.</p>
<p>Validación con la hoja 3.1 del archivo local 03_FGT de Pobreza. En 240 cruces de 2016–2025 la diferencia absoluta de pobreza fue menor a 0,005 puntos. Se excluyó Lima porque el cuadro la divide. En 2025 la desviación máxima del CV fue 0,742 puntos. Esta prueba no valida otros indicadores.</p>
<p>Desde la raíz de UTB ejecutar en orden <code>Rscript nutricion/analisis.R</code>, <code>Rscript nutricion/validar.R</code> y <code>python3 nutricion/informe.py</code>. Se necesitan data.table, foreign y readxl. Los DBF anteriores a 2020 y los CSV posteriores se leen por separado.</p></details>
<a href="estimaciones.csv">Estimaciones</a> · <a href="cambios.csv">Cambios</a> · <a href="cobertura.csv">Cobertura ENDES</a> · <a href="validacion.csv">Validación</a>
<script>
const data=DATASET, $=id=>document.getElementById(id),sel=$('serie'),yr=$('year'),mode=$('modo'),fmt=x=>x==null?'—':x.toFixed(1).replace('.',',');
const names={imc:'IMC medio',delgadez:'Delgadez',normal:'IMC normal',exceso:'Exceso de peso',sobrepeso:'Sobrepeso',obesidad:'Obesidad',nbi:'Al menos una NBI',agua_red:'Agua de red',desague_red:'Desagüe por red',electricidad:'Alumbrado eléctrico',hacinamiento:'Hacinamiento',pobreza:'Pobreza monetaria',extrema:'Pobreza extrema',ingreso_pc:'Ingreso per cápita',gasto_pc:'Gasto per cápita',alimentos_pc:'Gasto alimentario GRU11HD per cápita'};
for(let k of Object.keys(data))sel.add(new Option(k.split(' · ')[0]+' · '+names[k.split(' · ')[1]],k));
sel.value='ENDES 18-59 Total · obesidad';
function draw(){
let k=sel.value,g=data[k],a=Object.values(g)[0],years=Object.keys(a),start=years.find(t=>a[t][0]!=null),y=years.includes(yr.value)?yr.value:'2025';
yr.innerHTML=years.map(t=>'<option>'+t+'</option>').join('');yr.value=y;
$('nota').innerHTML=(k.endsWith('imc')?'kg/m²':k.endsWith('_pc')?'S/ mensuales por persona':'Porcentaje')+' · Δ '+start+'–2025 · <span class=ref>* CV mayor a 15 %</span> · † Sin CV · <i class=m>m Solo muestra</i> · 2020 con cobertura alterada';
let html='<table><tr><th>Departamento</th>'+years.map(t=>'<th>'+t+'</th>').join('')+'<th>Δ</th><th>IC 95 %</th><th>CV %</th><th>n</th></tr>';
for(let [d,b] of Object.entries(g)){
html+='<tr><td>'+d+'</td>';
for(let t of years){let [v,l,h,c,n,m]=b[t],info=d+' · '+t+' · '+fmt(v??m)+' · IC 95 % '+fmt(l)+' a '+fmt(h)+' · CV '+fmt(c)+' % · n '+n;
html+='<td tabindex="0" title="'+info+'" class="'+(m!=null?'m':c>15?'ref':'')+'">'+[fmt(v??m),fmt(c),n][mode.selectedIndex]+(m!=null?'m':c==null?'†':c>15?'*':'')+'</td>'}
let [v,l,h,c,n]=b[y];html+='<td><b>'+fmt(b[2025][0]-b[start][0])+'</b></td><td>'+fmt(l)+' – '+fmt(h)+'</td><td>'+fmt(c)+'</td><td>'+n+'</td></tr>'}
$('box').innerHTML=html+'</table>';$('detalle').textContent='';
}
$('box').onfocusin=e=>$('detalle').textContent=e.target.title;
sel.onchange=yr.onchange=mode.onchange=draw;draw()
</script></html>'''
(root/'Informe.html').write_text(html.replace('DATASET',json.dumps(groups,ensure_ascii=False)))
