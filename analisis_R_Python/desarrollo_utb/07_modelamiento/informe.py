from pathlib import Path
import csv,html,math,json,hashlib
O=Path(__file__).resolve().parent
def read(n):
 with (O/(n+'.csv')).open(encoding='utf-8-sig') as f:return list(csv.DictReader(f))
def fmt(x,n=3):
 if x=='':return '—'
 if isinstance(x,int):return str(x)
 try: return f'{float(x):.{n}f}'.replace('.',',').replace('-','−')
 except:return html.escape(x)
def pv(x):return '&lt;0,001' if x!='' and float(x)<.001 else fmt(x)
def ci(r):return fmt(r['li'])+' a '+fmt(r['ls'])
def table(headers,rows):
 return '<div class="scroll"><table><thead><tr>'+''.join('<th>'+x+'</th>' for x in headers.split('|'))+'</tr></thead><tbody>'+''.join('<tr>'+''.join('<td>'+str(x)+'</td>' for x in row)+'</tr>' for row in rows)+'</tbody></table></div>'
def dotplot(rows,field,lo,hi,ref):
 X=lambda t:245+430*(float(t)-lo)/(hi-lo)
 h=len(rows)*33+45
 body='<svg viewBox="0 0 780 '+str(h)+'" role="img" aria-label="Estimaciones e intervalos del 95 %">'
 for t in [lo,ref,hi]:
  body+=f'<path d="M{X(t)} 6V{h-33}" stroke="'+('#596776' if t==ref else '#d4e1e0')+f'"/><text x="{X(t)}" y="{h-10}" text-anchor="middle">{fmt(t,2)}</text>'
 for i,(label,r) in enumerate(rows):
  y=22+33*i
  body+=f'<text x="4" y="{y+5}">{label}</text><path d="M{X(r["li"])} {y}H{X(r["ls"])}" stroke="#408683" stroke-width="3"/><circle cx="{X(r[field])}" cy="{y}" r="5" fill="#073e50"/><text x="772" y="{y+5}" text-anchor="end">{fmt(r[field])}</text>'
 return body+'</svg>'
def chart(curve=False):
 rows=read('curva' if curve else 'muestra_principal')
 k='incidencia' if curve else 'residuo_x'
 v='cambio' if curve else 'residuo_y'
 xx=[math.log2(1+float(r[k])) if curve else float(r[k]) for r in rows]
 lo,hi=min(xx),max(xx);lim=1.6 if curve else math.ceil(max(abs(float(r[v])) for r in rows))
 X=lambda t:64+(t-lo)*670/(hi-lo)
 Y=lambda t:156-135*float(t)/lim
 body='<svg viewBox="0 0 780 380" role="img" aria-label="Relación ajustada">'
 for y in [-lim,0,lim]:
  body+=f'<path d="M64 {Y(y)}H734" stroke="#afc1c7"/><text x="56" y="{Y(y)+4}" text-anchor="end">{fmt(y,1)}</text>'
 for i in range(6):
  x=lo+(hi-lo)*i/5
  body+=f'<text x="{X(x)}" y="321" text-anchor="middle">{fmt(2**x-1,0) if curve else fmt(x,1)}</text>'
 if curve:
  pts=lambda field:[f'{X(x)},{Y(r[field])}' for x,r in zip(xx,rows)]
  body+='<polygon fill="#badfdc" opacity=".7" points="'+' '.join(pts('li')+pts('ls')[::-1])+'"/><polyline fill="none" stroke="#00746d" stroke-width="3" points="'+' '.join(pts(v))+'"/>'
 else:
  for x,r in zip(xx,rows):
   body+=f'<circle fill="#147c79" opacity=".6" r="4" cx="{X(x)}" cy="{Y(r[v])}"><title>{r["departamento"]} · {r["anio"]}</title></circle>'
  beta=float(read('principal')[0]['beta'])
  body+=f'<path d="M64 {Y(beta*lo)}L734 {Y(beta*hi)}" stroke="#b54923" stroke-width="3"/>'
 return body+'<text x="390" text-anchor="middle" y="360">'+('Incidencia de dengue por 100.000 · escala logarítmica' if curve else 'Presión de dengue tras descontar departamento y año')+'</text></svg>'
main=read('principal');pp=read('conteos');ss=[r for r in read('sensibilidad') if r['resultado']=='captacion'];loo=sorted(read('influencia'),key=lambda r:float(r['beta']))
labels=['Captación de SR','Examen de SR','Examen de contactos','Casos nuevos por 100.000','TPI sobre censados']
counts=['SR identificados','Atenciones en mayores de 15','Baciloscopías','Casos nuevos de TB','SR examinados','Contactos examinados','Pruebas rápidas de sensibilidad']
h="""<!doctype html><html lang="es"><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>UTB | Modelamiento 2018–2025</title><style>
body{margin:0;background:#f4f7f6;color:#143449;font:16px/1.58 system-ui}main,header div{max-width:1050px;margin:auto;padding:24px}header{background:#10384a;color:white}h1,h2{font-family:Georgia;line-height:1.15}h1{font-size:clamp(30px,4vw,48px)}h2{font-size:29px;margin-top:5px}h3{font-size:19px}section{padding:24px;margin:20px 0;background:white;border:1px solid #dbe6e5;border-radius:12px}small,.note{color:#506778;font-size:14px}.tag{color:#007369;font-weight:700;letter-spacing:1px}header .tag,header a{color:#b1efdc}a{color:#026c68}summary{font-weight:650;color:#00675f;cursor:pointer}details{margin:16px 0}svg{width:100%;max-width:870px;display:block;margin:auto}svg text{font:15px system-ui;fill:#19384a}.scroll{overflow:auto}table{width:100%;border-spacing:0;font-size:14px;font-variant-numeric:tabular-nums}td,th{padding:9px;text-align:right;border-bottom:1px solid #dae4e5;white-space:nowrap}td:first-child,th:first-child{text-align:left}th{background:#183f52;color:white}tr:nth-child(even){background:#f4f8f8}.call{background:#e2f2ed;border-left:4px solid #01786e;padding:16px}.warning{background:#fff0db;border-color:#bd6424}.fig{display:flex;gap:16px;flex-wrap:wrap}.fig div{flex:1;background:#e5f2ef;padding:14px;min-width:170px}.fig b{display:block;font-size:26px;color:#005f5d} @media(max-width:600px){main,header div,section{padding:12px}} @media print{body{background:white;font-size:11pt}header{background:white;color:#143449}header .tag{color:#007369}nav{display:none}section{break-before:page;padding:0;border:none}section:first-child{break-before:auto}table{font-size:9pt}svg,tr{break-inside:avoid}td,th{padding:4px}*{print-color-adjust:exact}}
</style><header><div><span class="tag">PERÚ · UTB · 2018–2025 · 13 DIC 2026</span><h1>¿Disminuyen las actividades de tuberculosis cuando aumenta el dengue?</h1><p>Estudio ecológico departamental con efectos fijos de territorio y año. Las unidades de análisis son años completos o de cierre pendiente, no personas ni episodios clínicos.</p><nav><a href="#principal">Captación</a> · <a href="#volumen">Volúmenes</a> · <a href="#robustez">Sensibilidad</a> · <a href="#pico">Brotes</a> · <a href="#contexto">Contexto</a> · <a href="#metodo">Método</a></nav></div></header><main>
<section id="principal"><span class="tag">01 / RESULTADO PRINCIPAL</span><h2>La captación estimada disminuye, con incertidumbre sobre la dirección real</h2>
<div class="fig"><div><b>−0,071</b>SR identificados por 100 atenciones</div><div><b>−0,185 a +0,043</b>Intervalo de confianza del 95 %</div><div><b>144 observaciones</b>21 territorios · 8 años</div></div>
<p>Al pasar, por ejemplo, de 99 a 199 casos de dengue por 100.000 habitantes, se duplica 1 + incidencia. El modelo estima alrededor de <b>7 sintomáticos respiratorios (SR) identificados menos por cada 10.000 atenciones</b> en mayores de 15 años. El intervalo va de unos 19 menos a 4 más. La comparación es compatible con una disminución y también con ausencia de asociación.</p>
<p>El análisis descriptivo encontró menor captación en 14 de 20 territorios entre años extremos. Aquí se aprovechan todos los años válidos y se descuentan diferencias persistentes entre territorios y cambios anuales comunes. Los contrastes responden a preguntas distintas.</p>"""
h+=chart()+"""<small>Cada punto es un departamento-año. El eje vertical representa SR por 100 atenciones tras descontar los dos efectos fijos. La línea muestra la pendiente ajustada. Los valores negativos son desviaciones, no conteos.</small><h3>Actividades de TB por duplicación de 1 + incidencia anual</h3>"""
h+=table('Resultado|n|Territorios|Cambio|IC 95 %|p|p bootstrap|p Holm',[[l,r['n'],r['territorios'],fmt(r['beta']),ci(r),pv(r['p']),pv(r['p_wild']),pv(r['p_holm'])] for l,r in zip(labels,main)])
h+='<p class="note">Captación en SR por 100 atenciones. Examen de SR, contactos y terapia preventiva infantil (TPI) en puntos porcentuales. Casos nuevos en unidades por 100.000. Holm se aplica a los dos desenlaces secundarios, examen de SR y de contactos. Los dos últimos son exploratorios.</p></section>'
h+='''<section id="volumen"><span class="tag">02 / CONTEOS Y DENOMINADORES</span><h2>Se registraron menos casos nuevos de TB por habitante en los años de mayor dengue</h2>
<p>Con regresión de Poisson y ajuste por población, la tasa de casos nuevos registrados fue un <b>1,98 % menor</b> por cada duplicación de 1 + incidencia (IC 95 % de 0,89 % a 3,06 % menor). La asociación persistió al excluir 2020–2021 y al excluir 2025 por separado. Al retirar Lima, la reducción estimada fue del 1,12 % y el intervalo incluyó ausencia de cambio (razón 0,989, IC 95 % 0,976 a 1,002).</p>'''
h+=dotplot(list(zip(counts,pp)),'razon',.93,1.08,1)
h+='<small>Razones de tasas e IC 95 %. La línea en 1 corresponde a igual tasa poblacional.</small>'
h+=table('Actividad por población|n|Razón|IC 95 %|p|p Holm (7)',[[l,r['n'],fmt(r['razon']),ci(r),pv(r['p']),pv(r['p_holm_7'])] for l,r in zip(counts,pp)])
h+='''<p class="call warning"><b>Los casos nuevos registrados dependen tanto de la enfermedad como de la detección.</b> El modelo lineal de tasas da un cambio absoluto de −0,95 por 100.000 con un intervalo que incluye cero. Poisson estima cambios relativos y da más influencia a observaciones con mayor conteo esperado. La evidencia depende de la escala y del peso de Lima.</p>
<h3>¿Dónde podría producirse la reducción?</h3>
<p>En la misma muestra de 144 observaciones, el conteo de SR por población tuvo una razón de 1,005 y las atenciones de 1,026. Los dos intervalos incluyen 1. Al usar las atenciones como denominador de SR, la razón fue 0,974 (0,926 a 1,025).</p>
<p>Los contactos examinados por habitante disminuyeron en el análisis exploratorio. También hubo menos contactos censados por habitante. Al cambiar el denominador a casos nuevos o a contactos censados, los intervalos incluyen 1. Conviene revisar el volumen de detección y el inicio del censo, antes de interpretar el hallazgo como pérdida de seguimiento.</p>'''
rows=[('Censados por población',read('robustez_conteos')[next(i for i,r in enumerate(read('robustez_conteos')) if r['resultado']=='contactos_censados')])]+list(zip(['Censados por caso nuevo','Examinados por contacto censado'],read('contactos_por_caso')))
h+=table('Contraste adicional|n|Razón|IC 95 %|p nominal',[[k,r['n'],fmt(r['razon']),ci(r),pv(r['p'])] for k,r in rows])
h+='<small>Los análisis adicionales de contactos son posteriores a la revisión de resultados. Los casos nuevos son un denominador aproximado, no una vinculación individual de contactos a cada caso.</small></section>'
h+='<section id="robustez"><span class="tag">03 / SENSIBILIDAD</span><h2>El tratamiento de los años sin registros cambia la magnitud</h2>'
rr=[ss[i] for i in [0,1,2,3,5,7,8,10,11]]
h+=dotplot([(l,r) for l,r in zip(['Principal','Sin pandemia','Hasta 2024','Solo confirmados','Dengue previo','Muestra común actual','Ceros hipotéticos','Original con ceros','Original sin imputar'],rr)],'beta',-.26,.13,0)
h+=table('Escenario de captación|n|Territorios|Cambio|IC 95 %|p',[[r['escenario'],r['n'],r['territorios'],fmt(r['beta']),ci(r),pv(r['p'])] for r in rr])
h+='''<p>Con valores originales de TB e imputación de cero en años sin registros se reproduce el resultado anterior (−0,027). Al mantener datos originales sin imputar, el cambio es −0,074. La selección de años influye más que la exclusión de las celdas de TB cuestionadas. El contraste del año anterior usa las mismas 117 filas que su comparador contemporáneo.</p><p>Al retirar por turnos cada uno de los 21 territorios, el coeficiente se mantuvo negativo, entre −0,111 al retirar Áncash y −0,037 al retirar Madre de Dios. La dirección fue más estable que la precisión.</p><details><summary>Ver las 21 exclusiones individuales</summary>'''
h+=table('Territorio retirado|n|Cambio|IC 95 %|p',[[r['escenario'],r['n'],fmt(r['beta']),ci(r),pv(r['p'])] for r in loo])+'</details></section>'
h+='''<section id="pico"><span class="tag">04 / INTENSIDAD Y DURACIÓN</span><h2>Los datos no identifican un umbral de desplazamiento</h2>
<p>Se ajustó una curva cúbica restringida con nodos en los percentiles 10, 50 y 90 de presión. La prueba del componente no lineal dio p = 0,248. No hay evidencia suficiente para elegir un punto de corte clínico u operativo a partir de esta curva.</p>'''
h+=chart(True)
h+='<small>Cambio estimado de SR por 100 atenciones respecto de la mediana (183,8 casos de dengue por 100.000). Banda puntual del 95 % para la diferencia. El intervalo se anula en el referente por construcción. Se muestra el rango P10–P90.</small><h3>Pico móvil de cuatro semanas</h3>'
h+=table('Ventanas válidas al año|Exposición|n|Cambio|IC 95 %|p bootstrap',[[r['escenario'].replace('1 ventanas','1 ventana'),'Incidencia anual' if r['exposicion']=='presion' else 'Pico móvil',r['n'],fmt(r['beta']),ci(r),pv(r['p_wild'])] for r in read('comparacion_picos')])
h+='''<p>Se requieren cuatro semanas consecutivas con datos para cada ventana. Para un mismo conjunto de 133 registros, la incidencia anual muestra una asociación negativa tan marcada como la del pico. La diferencia con el modelo principal refleja también selección de territorios y años con más semanas registradas. La evidencia del pico pierde precisión al exigir más ventanas.</p>
<h3>Cuatro semanas adicionales por encima del percentil 90</h3>'''
h+=table('Semanas evaluables|n|Territorios|Cambio|IC 95 %|p bootstrap|p con incidencia',[[r['escenario'],r['n'],r['territorios'],fmt(r['beta']),ci(r),pv(r['p_wild']),pv(r['p_con_incidencia'])] for r in read('duracion_cobertura')])
h+='''<p>Se cuentan semanas, no necesariamente consecutivas, con casos por encima del P90 de la misma semana ±2 semanas en años anteriores desde 2015. Se exige un mínimo de 12 observaciones de al menos tres años. La ventana es circular al cambio de año y considera la SE 53. Una semana sin fila no se trata como cero. Esto puede seleccionar departamentos de mayor notificación.</p><p>Con al menos 40 semanas evaluables, el estimador es negativo. La señal se debilita al exigir todas las semanas y al incluir simultáneamente incidencia anual. Los mínimos de cobertura son decisiones exploratorias. El P90 describe presión inusual, sin demostrar que las actividades de TB se interrumpan en esa semana.</p></section>
<section id="contexto"><span class="tag">05 / DIFERENCIAS DE CONTEXTO</span><h2>La variación entre contextos sigue siendo incierta</h2><p>Cada modelo agrega por separado un indicador del año anterior y su interacción con la presión de dengue. Se muestra el cambio esperado en captación para valores bajos y altos del indicador, dentro de su distribución observada.</p>'''
intr=read('interacciones')
h+=table('Indicador previo|n|P25|Cambio en P25|P75|Cambio en P75|p interacción',[[l,r['n'],fmt(r['valor'],2),fmt(r['pendiente']),fmt(t['valor'],2),fmt(t['pendiente']),pv(t['p_interaccion'])] for l,r,t in zip(['Enfermería por 10.000','Hacinamiento (%)','Pobreza (%)','Obesidad (%)','Delgadez (%)'],intr[::3],intr[2::3])])
h+='''<p>Los resultados no permiten establecer que la disponibilidad de personal amortigüe la asociación, ni que la pobreza o el hacinamiento la intensifiquen. Enfermería mide dotación del primer nivel, no dedicación a TB. De 109 observaciones con delgadez previa, 108 son referenciales. Las estimaciones nutricionales corresponden a población de 18–59 años. El modelo no incorpora el error de medición de las encuestas.</p>
<details><summary>Valores de referencia e intervalos completos</summary>'''
h+=table('Variable|Percentil|Valor|Pendiente|IC 95 %',[[r['modificador'],r['percentil'],fmt(r['valor']),fmt(r['pendiente']),ci(r)] for r in intr])+'</details></section>'
h+='''<section id="metodo"><span class="tag">06 / MÉTODO Y REPRODUCCIÓN</span><h2>Qué estima el análisis</h2>
<p><b>Muestra.</b> El panel incluye 200 combinaciones de 25 territorios y ocho años. En 146 hay captación e incidencia utilizables. Moquegua y Apurímac aportan una sola observación válida cada uno y se retiran por falta de contraste interno. Huancavelica y Tacna carecen de registros utilizables de dengue. El modelo principal usa 144 observaciones de 21 territorios. Los otros modelos seleccionan filas por desenlace.</p>
<p><b>Exposición.</b> Logaritmo en base 2 de 1 más los casos confirmados y probables por 100.000 habitantes. En el contraste de picos se sustituye la incidencia anual por la tasa máxima acumulada de cuatro semanas con cierre en el año. En el análisis de duración se usa el número de semanas sobre el P90 dividido entre cuatro.</p>
<p><b>Estimación.</b> Regresiones lineales sin pesos con efectos fijos de departamento y año. Los modelos de conteos usan pseudomáxima verosimilitud de Poisson, enlace logarítmico y el logaritmo del denominador como offset. Los modelos principales de conteos convergieron, sin ceros en sus muestras candidatas. Los descartes y denominadores se detallan en conteos.csv.</p>
<p><b>Incertidumbre.</b> Errores agrupados por territorio y pruebas bilaterales con nivel 0,05. Intervalos convencionales agrupados. En los modelos lineales señalados se contrasta además la hipótesis nula mediante 9.999 réplicas de bootstrap silvestre restringido, con pesos de Rademacher por territorio y estadístico t. Se utiliza corrección de Holm para las dos actividades secundarias y, por separado, como comprobación exploratoria posterior para siete conteos. Los demás contrastes son exploratorios y no están corregidos globalmente.</p>
<p><b>Límites.</b> El ajuste absorbe diferencias territoriales estables y cambios anuales comunes. No elimina cambios locales de acceso, vigilancia o capacidad de registro. Las observaciones sin dengue pueden ser informativas. El cierre de 2025 está por confirmar. La frecuencia anual impide identificar la semana de inicio, duración de una interrupción o reasignación de personal.</p>
<p class="call"><b>Aplicación al tablero.</b> Mostrar presión de dengue, captación, diagnóstico y continuidad de contactos por separado. Evitar etiquetar a un territorio como afectado causalmente o trasladar una pendiente nacional a una pérdida prevista de casos por departamento.</p>
<p>Fuentes locales del proyecto UTB · paneles histórico, anual, semanal y sensibilidad. El paquete contiene la muestra efectiva, resultados por modelo, scripts y versiones de R. Sin cambios en el dashboard.</p></section></main></html>'''
(O/'Informe_modelos.html').write_text(h)
files=list((O.parent/'05_paneles').glob('*.csv'))
(O/'huellas.json').write_text(json.dumps({f.name:hashlib.sha256(f.read_bytes()).hexdigest() for f in files if f.stem in ['historico_tb','anual','sensibilidad','semanal']},indent=2))
for k in ['principal','sensibilidad','interacciones','conteos','comparacion_picos','duracion_cobertura','contactos_por_caso','influencia','robustez_conteos','curva']:
 assert read(k)
assert len(read('muestra_principal'))==144 and len(read('muestras'))==200 and len(read('influencia'))==21
assert len(ss)==12 and abs(float(main[0]['beta'])+.070799)<.00001
assert '>nan<' not in h.lower() and 'NaN' not in h
