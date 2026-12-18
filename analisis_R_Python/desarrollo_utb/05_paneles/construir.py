from pathlib import Path
import pandas as p,numpy as np,unicodedata,re,hashlib,json,html
O=Path(__file__).resolve().parent
R=O.parent.parent
Q=O.parent/'03_control_calidad'
B=O.parent/'04_resolucion'
inputs={}
def load(f,**kw):
 f=Path(f)
 inputs[str(f.relative_to(R))]=hashlib.sha256(f.read_bytes()).hexdigest()
 return p.read_excel(f,**kw) if f.suffix=='.xlsx' else p.read_csv(f,**kw)
def norm(s):return unicodedata.normalize('NFD',s.strip().upper()).encode('ascii','ignore').decode()
def slug(s):return norm(s).lower().replace(' ','_')
def src(n):return load(B/(n+'.csv'))
def join(a,b,k):
 n=len(a);c=a.merge(b,how='left',on=k,validate='m:1')
 assert len(c)==n
 return c
K=['codigo','anio'];W=K+['se']
d=src('dengue_anual');geo=d[['codigo','departamento']].drop_duplicates().sort_values('codigo')
codes=dict(zip(geo.departamento.map(norm),geo.codigo))
assert len(geo)==25
D=load(Q/'disponibilidad.csv',low_memory=False)
def wide(f):
 b=D[D.fuente==f].pivot(index=K,columns='variable',values='valor')
 b.columns=[slug(i) for i in b.columns];return b.reset_index()
cl=load(next(R.glob('clima_dep*lsx')))
cl=cl[cl.ano>=2015].rename(columns={'ano':'anio','semana':'se','fecha':'inicio'})
cl['codigo']=cl.departamento.map(norm).map(codes)
cal=cl[['anio','se','inicio']].drop_duplicates().sort_values('inicio')
assert cal.inicio.diff().dropna().dt.days.eq(7).all() and not cal.duplicated(['anio','se']).any()
grid=geo.merge(cal,how='cross')
cols=['tmean','tmin','tmax','rdiu','humr','ptot','n_dias']
w=join(grid,cl[cl.codigo!=15][W+cols],W)
for n,s in [('LIMA','lima'),('LIMA METROPOLITANA','metropolitana')]:
 r=cl[cl.departamento==n].copy();r['codigo']=15
 w=join(w,r[W+cols].rename(columns={k:k+'_'+s for k in cols}),W)
w['clima_estado']=np.select([w.codigo.eq(15),w.n_dias.lt(7),w.humr.isna()],['Lima separada','Semana incompleta','Sin humedad'],'Presente')
h=load(Q/'casos_dengue.xlsx.agregado.csv')
u=h.pivot_table(index=W,columns='tipo',values='n',aggfunc='sum',fill_value=0).reset_index().rename(columns={'C':'confirmados','P':'probables'})
w=join(w,u,W).sort_values(['codigo','inicio'])
w['casos']=w.confirmados+w.probables
w['registro']=np.select([w.inicio>p.Timestamp('2026-11-22'),w.casos.isna()],['Fuera del corte','Sin registros'],'Con registros')
assert w.casos.sum()==h.n.sum()==1005882
w['casos_4s']=w.groupby('codigo').casos.transform(lambda x:x.rolling(4,min_periods=4).sum())
w['se_con_dato_4s']=w.groupby('codigo').casos.transform(lambda x:x.rolling(4,min_periods=1).count())
agg=w.groupby(K).agg(casos_control=('casos',lambda x:x.sum(min_count=1)),se_con_casos=('casos','count'),pico_4s=('casos_4s','max'),ventanas_validas=('casos_4s','count')).reset_index()
d=join(d,agg,K);assert np.allclose(d.casos,d.pop('casos_control'),equal_nan=True)
w=join(w,src('tb_estricto')[K+['poblacion']],K)
w['tasa_se']=1e5*w.casos/w.poblacion
s=load(R/'nutricion/estimaciones.csv').rename(columns={'d':'codigo','fuente':'encuesta'})
sv=s[~s.encuesta.str.contains('Hombres|Mujeres')]
vals=sv.pivot(index=K,columns='indicador',values='valor').reset_index()
prec=sv.pivot(index=K,columns='indicador',values='precision').add_prefix('calidad_').reset_index()
a=geo.merge(p.DataFrame({'anio':range(2013,2027)}),how='cross')
for b in [d.drop(columns='departamento'),wide('RRHH'),wide('TB histórica'),wide('Panel anterior'),vals,prec,src('tb_estricto').drop(columns=['departamento','fuente','fecha_captura'])]:
 a=join(a,b,K)
a=join(a,D.query("fuente=='Panel anterior' and variable=='tos'")[K+['estado']].rename(columns={'estado':'calidad_tos'}),K)
a['corte_rrhh']=a.anio.map({2022:'Julio',2026:'Octubre'}).fillna('Anual').where(a.anio>=2015)
a['estado_tb']=np.select([a.anio==2025,a.anio.between(2018,2024)],['Cierre pendiente','Serie principal'],'Fuera de serie principal')
alerts=src('decisiones_TB').query("departamento!='Todos'").groupby(['departamento','anio']).campo.agg('|'.join).reset_index(name='campos_en_revision')
a=join(a,alerts,['departamento','anio'])
for k,v,m in [('incidencia','casos',1e5),('tasa_pico_4s','pico_4s',1e5),('sr_100mil','sr_identificados',1e5),('atenciones_100mil','atenciones_mayores_15',1e5),('baciloscopias_100mil','baciloscopias_dx',1e5),('enfermeria_10mil','enfermeros_primer_nivel',1e4),('medicos_10mil','medicos_primer_nivel',1e4)]:
 a[k]=m*a[v]/a.poblacion
a['presion']=np.log2(1+a.incidencia)
strict=a[a.anio.between(2018,2025)].copy()
assert strict[['captacion','incidencia']].dropna().shape[0]==146
raw=src('tb_fuente')
sens=[]
for version,b in [('original',raw),('estricta',src('tb_estricto'))]:
 for escenario,v in [('observados','casos'),('ausencia como cero','casos_supone_cero')]:
  z=join(b[K+['departamento','poblacion','captacion','examen','contactos','diagnostico','tpi']],d[K+[v,'sin_registros']],K).rename(columns={v:'casos'})
  z['incidencia']=1e5*z.casos/z.poblacion
  z['version_tb']=version;z['escenario']=escenario;sens.append(z)
sens=p.concat(sens)
f=src('dengue_previsto').drop(columns=['dep','mes']).rename(columns={'casos':'previstos','inf':'inferior','sup':'superior'})
fc=f[['anio','se']].drop_duplicates().sort_values(['anio','se'])
fc['inicio']=p.date_range('2026-08-30',periods=len(fc),freq='7D')
assert len(fc)==30 and fc.inicio.iloc[-1]==p.Timestamp('2027-03-21')
pr=join(geo.merge(fc,how='cross'),f,W)
pr['estado_modelo']=np.where(pr.previstos.notna(),'Modelado','Fuera del modelo')
cut=p.Timestamp('2026-12-13')
pr['fase']=np.select([pr.inicio<cut,pr.inicio==cut],['Transcurrida','En curso'],'Futura')
c=src('clima_semanal_reconstruido');c.inicio=p.to_datetime(c.inicio)
pr=join(pr,c[['codigo','inicio','dias','dias_lluvia_con_dato','prcp','tmean_C_hipotesis','tmin_C_hipotesis','tmax_C_hipotesis']],['codigo','inicio'])
pr['clima_estado']=np.select([pr.dias.isna(),pr.dias.lt(7),pr.dias_lluvia_con_dato.lt(7)],['Fuera del horizonte','Semana incompleta','Lluvia incompleta'],'Validar escala')
assert pr.previstos.count()==570 and pr.dias.count()==650
pr=join(pr,w[W+['casos','registro']],W);pr['registro']=pr.registro.fillna('Fuera del corte')
env=src('exposicion_escenarios')
base=geo.copy()
for y,vs in [(2025,['poblacion','captacion','examen','contactos','diagnostico','hacinamiento','pobreza','extrema','nbi','delgadez','calidad_delgadez','campos_en_revision']),(2026,['medicos_primer_nivel','enfermeros_primer_nivel','con_modelo_2026_27'])]:
 base=join(base,a[a.anio==y][['codigo']+vs].rename(columns={k:k+'_'+str(y) for k in vs if k!='con_modelo_2026_27'}),'codigo')
for k in ['inundacion','movimientos']:
 base=join(base,env[env.peligro==k][['codigo','min_pct','max_pct','pct_solo_clasificados']].rename(columns={v:k+'_'+v+'_2023' for v in ['min_pct','max_pct','pct_solo_clasificados']}),'codigo')
for k,v in [('observado',w.query('anio==2026 and 44<=se<=47')),('previsto',pr[pr.inicio.between('2026-12-20','2027-01-10')])]:
 assert len(v)==100
 g=v.groupby('codigo')['casos' if k=='observado' else 'previstos']
 base=join(base,p.DataFrame({k+'_4s':g.sum(min_count=4),k+'_se_validas':g.count()}).reset_index(),'codigo')
 base[k+'_100mil_ref2025']=1e5*base[k+'_4s']/base.poblacion_2025
for k in ['medicos','enfermeros']:base[k+'_10mil_ref2025']=1e4*base[k+'_primer_nivel_2026']/base.poblacion_2025
for k in ['captacion','examen','contactos']:
 b=a[a.anio.between(2022,2024)].groupby('codigo')[k]
 base['delta_'+k+'_pp']=base[k+'_2025']-base.codigo.map(b.median().where(b.count()==3))
frames={'anual':a,'historico_tb':strict,'semanal':w,'prospectivo':pr,'insumos_mcda':base,'sensibilidad':sens,'encuestas':s,'ambiente':env}
print({k:v.shape for k,v in frames.items()})
print(base.count().tail(11))
# Metadatos por campo y tabla
meta={}
def put(k,label,unit='categoría',formula='Directo',use='',direction='Contexto'):
 meta[k]=[label,unit,formula,use or rule,direction,source]
def words(txt,unit='categoría'):
 for line in txt.split('|'):
  k,label=line.split(':');put(k,label,unit)
source='Catálogo UTB y calendario'
rule='Identifica la unidad de análisis. Conservar los códigos 01–25.'
words('codigo:Código departamental|departamento:Departamento o Callao|anio:Año de referencia, epidemiológico en series semanales|se:Semana epidemiológica|inicio:Domingo inicial de la semana|fase:Posición temporal al 13 de diciembre de 2026')
source='Base_TB_Peru_2018_2025 · tb_estricto.csv'
rule='Conteo registrado. Revisar alertas de origen y cierre 2025. No inferir causalidad.'
for k,_,label,*_ in load(next(R.glob('Base_TB*')),sheet_name=1).values:
 if k in strict and k not in meta:put(k,str(label),'%' if k.startswith('pct_') else 'personas' if k=='poblacion' else 'conteo')
words('campos_en_revision:Campos excluidos del escenario estricto, separados por barra vertical|cierre_por_confirmar:Cierre 2025 por confirmar|estado_tb:Cobertura de la serie principal|version_tb:Fuente original o exclusión selectiva de celdas')
for k,label,num,den in [('captacion','Identificación de sintomáticos respiratorios por 100 atenciones','sr_identificados','atenciones_mayores_15'),('examen','Examen entre sintomáticos identificados','sr_examinados','sr_identificados'),('contactos','Examen entre contactos censados','contactos_examinados','contactos_censados'),('tpi','Terapia preventiva en menores de cinco años censados','contactos_menores_5_tpi','contactos_censados_menores_5')]:
 put(k,label,'por 100 atenciones' if k=='captacion' else '%',f'100 × {num} / {den}','Examinar ambos conteos. El denominador de TPI incluye censados, no necesariamente elegibles.','Menor valor requiere revisión')
for k,label,num in [('diagnostico','Tasa de casos nuevos registrados de TB','casos_nuevos'),('sr_100mil','Volumen de captación','sr_identificados'),('atenciones_100mil','Actividad asistencial en mayores de 15 años','atenciones_mayores_15'),('baciloscopias_100mil','Baciloscopías de diagnóstico','baciloscopias_dx')]:
 put(k,label,'por 100.000',f'100000 × {num} / poblacion','Carga registrada y actividad dependen también de la detección.','Mayor carga registrada' if k=='diagnostico' else 'Contexto')
source='Poblacion con tuberculosis 2013 - 2024.xlsx'
put('notificados','Población con TB según serie histórica','personas',use='Contrastar definiciones antes de comparar con casos nuevos.')
source='RRHH_Tuberculosis_Peru_2015_2026.xlsx'
rule='Aproximación de capacidad. Las categorías se solapan. Julio de 2022 y octubre de 2026 son cortes parciales.'
for k in D.query("fuente=='RRHH'").variable.unique():put(slug(k),k,'personas')
put('corte_rrhh','Corte de personal')
for k,v in [('enfermeria','enfermeros'),('medicos','medicos')]:put(k+'_10mil','Densidad de '+v+' del primer nivel','por 10.000','10000 × '+v+'_primer_nivel / poblacion',direction='Menor capacidad relativa')
source='casos_dengue.xlsx · agregado C/P'
rule='Ausencia de filas no confirma cero casos. El corte de 2026 llega a SE 47.'
words('sin_registros:Ausencia de registros de dengue en el año|registro:Presencia o ausencia de registros semanales y corte|corte_parcial:Año de dengue incompleto|escenario:Tratamiento de años sin registros')
words('confirmados:Dengue confirmado C|probables:Dengue probable P','casos')
put('casos','Dengue registrado','casos','C + P por territorio y periodo',direction='Mayor presión registrada')
put('casos_supone_cero','Conteo alternativo de dengue','casos','COALESCE(casos, 0)','Exclusivo de sensibilidad. Nunca rotular como observado.')
for k,label,f in [('se_con_casos','Semanas anuales con casos','Contar semanas con filas'),('se_con_dato_4s','Semanas con registros en la ventana móvil','Contar semanas con filas entre t−3 y t'),('ventanas_validas','Ventanas completas terminadas en el año','Contar casos_4s no vacíos')]:put(k,label,'ventanas' if k=='ventanas_validas' else 'semanas',f)
put('casos_4s','Dengue acumulado móvil','casos','Suma de cuatro semanas consecutivas con registros')
put('pico_4s','Máximo móvil con cierre en el año','casos','Máximo de casos_4s','Puede incluir semanas del año anterior. Ver ventanas_validas.')
for k,v,l in [('incidencia','casos','Incidencia anual de dengue'),('tasa_se','casos','Incidencia semanal de dengue'),('tasa_pico_4s','pico_4s','Pico de incidencia acumulada')]:put(k,l,'por 100.000','100000 × '+v+' / poblacion',direction='Mayor presión')
put('presion','Presión anual transformada','log₂','log₂(1 + incidencia)','Un incremento unitario duplica 1 + incidencia.')
source='pronosticos_Dengue_marzo_2027.xlsx'
rule='Proyección semanal para 19 territorios. Emisión sin confirmar. No sumar límites como intervalo acumulado.'
words('con_modelo_2026_27:Territorio con modelo en la entrega 2026–2027|estado_modelo:Cobertura estructural del modelo de dengue')
words('previstos:Casos semanales pronosticados|inferior:Límite inferior del 95 % según fuente|superior:Límite superior del 95 % según fuente','casos')
source='clima_dep_sem_final.xlsx'
rule='Verificar unidad en metadatos antes de modelar. Las dos series de Lima se mantienen separadas.'
for k,l,u in [('tmean','Temperatura media','°C aparente'),('tmin','Temperatura mínima','°C aparente'),('tmax','Temperatura máxima','°C aparente'),('ptot','Precipitación total','escala fuente'),('humr','Humedad relativa','% aparente'),('rdiu','Rango térmico diario','°C aparente'),('n_dias','Días cubiertos','días')]:
 for suffix,zone in [('',''),('_lima',' · serie LIMA'),('_metropolitana',' · serie LIMA METROPOLITANA')]:put(k+suffix,l+zone,u)
put('clima_estado','Cobertura y comparabilidad climática')
source='pronostico_6meses_depa_diario.csv · reconstrucción semanal'
rule='Escenario climático. Confirmar escala y verificar días antes de interpretar.'
for k in ['tmean','tmin','tmax']:put(k+'_C_hipotesis',meta[k][0]+' prevista provisional','°C hipotéticos','Promedio de valores diarios − 273,15')
put('prcp','Precipitación pronosticada semanal','escala fuente','Suma solo con siete días válidos')
words('dias:Días previstos de temperatura|dias_lluvia_con_dato:Días con precipitación informada','días')
source='nutricion/estimaciones.csv'
rule='Leer población, año y precisión. CV mayor a 15 % es referencial. Sin ponderación no generalizar.'
words('encuesta:Fuente y subgrupo|indicador:Identificador de la medida|unidad:Unidad declarada|precision:Calidad de la estimación|peso:Nombre del ponderador')
words('valor:Estimación ponderada|ee:Error estándar|inf95:Límite inferior del IC95 %|sup95:Límite superior del IC95 %|solo_muestra:Descripción muestral sin peso','según unidad')
words('n:Tamaño de muestra analizada|upm:Unidades primarias de muestreo|solitarios:Estratos con una unidad primaria','conteo')
put('cv','Coeficiente de variación','%','100 × ee / |valor|')
for k,label,form in [('nbi','Hogares con al menos una NBI','Suma NBI1 a NBI5 > 0'),('hacinamiento','Hogares con hacinamiento','NBI2'),('agua_red','Hogares con agua de red','P110 en 1–3'),('desague_red','Hogares con desagüe de red','P111A en 1–2'),('electricidad','Hogares con electricidad','P1121'),('pobreza','Población en pobreza','POBREZA ≤ 2'),('extrema','Población en pobreza extrema','POBREZA = 1'),('delgadez','Delgadez','IMC < 18,5'),('normal','IMC normal','18,5 ≤ IMC < 25'),('sobrepeso','Sobrepeso','25 ≤ IMC < 30'),('obesidad','Obesidad','IMC ≥ 30'),('exceso','Exceso de peso','IMC ≥ 25'),('imc','IMC medio','kg / m²'),('ingreso_pc','Ingreso mensual por persona','INGHOG2D / 12 / MIEPERHO'),('gasto_pc','Gasto mensual por persona','GASHOG2D / 12 / MIEPERHO'),('alimentos_pc','Gasto alimentario monetario por persona','GRU11HD / 12 / MIEPERHO')]:
 survey=sv.loc[sv.indicador==k,'encuesta'].iloc[0]
 put(k,label,sv.loc[sv.indicador==k,'unidad'].iloc[0],survey+' · media ponderada de '+form,rule+(' Adultos de 18–59 años. No extrapolar a pacientes TB.' if 'ENDES' in survey else ' Gasto nominal no mide ingesta.' if k.endswith('_pc') else ''),'Vulnerabilidad potencial' if k in ['nbi','pobreza','extrema','hacinamiento','delgadez'] else 'Contexto')
 put('calidad_'+k,'Precisión de '+label.lower())
source='analisis_utb/panel.csv'
rule='Indicador previo. No equiparar tos con diagnóstico de TB.'
put('tos','Tos declarada en ENDES','%','QS500 = 1 entre respuestas 1 y 2')
put('n_tos','Muestra para tos','personas')
put('calidad_tos','Disponibilidad de ponderación para tos')
put('deficit','Hogares con déficit de servicios','%','P110 > 3 o P111A > 2 o P1121 = 0')
source='CENEPRED · Tablas 1 y 2 · escenario 2023'
rule='Exposición estructural. Los extremos son escenarios y no intervalos estadísticos.'
put('peligro','Tipo de peligro')
words('centros:Centros poblados tabulados|sin_poblacion:Centros sin población informada|sin_nivel:Centros sin nivel clasificado','centros')
words('poblacion_con_dato:Población tabulada total T|poblacion_sin_nivel:Población sin clasificación U','personas')
for k,label,fm in [('min_pct','Exposición mínima','100 × A / T'),('max_pct','Exposición máxima','100 × (A + U) / T'),('pct_solo_clasificados','Exposición entre clasificados','100 × A / (T − U)')]:
 put(k,label,'% ',fm+' · A = población en alto o muy alto',direction='Mayor exposición')
 for hazard in ['inundacion','movimientos']:put(hazard+'_'+k+'_2023',hazard+' · '+label,'% ',meta[k][2],direction='Mayor exposición')
for col in base:
 if col.endswith(('_2025','_2026')):
  x=meta[col[:-5]].copy();x[0]+=' · '+col[-4:];meta[col]=x
source='Integración MCDA · 13 diciembre 2026'
rule='Escenario de comparación. Requiere cuatro semanas completas. Población fija de 2025, sin extrapolar a población actual.'
for side,period in [('observado','SE 44–47 de 2026'),('previsto','SE 51–52 de 2026 y 1–2 de 2027')]:
 put(side+'_4s','Dengue '+side+' · '+period,'casos','Suma completa de cuatro semanas')
 put(side+'_se_validas','Semanas válidas · '+period,'semanas','Conteo de semanas con dato')
 put(side+'_100mil_ref2025','Dengue '+side+' · '+period,'por 100.000','100000 × '+side+'_4s / poblacion_2025',direction='Mayor presión')
for v in ['medicos','enfermeros']:put(v+'_10mil_ref2025','Densidad provisional de '+v,'por 10.000','10000 × '+v+'_primer_nivel_2026 / poblacion_2025','Personal de octubre de 2026 y población fija de 2025.','Menor capacidad')
for v in ['captacion','examen','contactos']:put('delta_'+v+'_pp','Cambio de '+v,'puntos porcentuales' if v!='captacion' else 'SR por 100 atenciones','2025 − mediana completa de 2022–2024','Caída histórica con cierre pendiente. No atribuir al dengue.','Descenso requiere revisión')
print('faltan',set().union(*(set(x) for x in frames.values()))-set(meta))
ranges=['2013–2026','2018–2025','2015 SE 1–2026 SE 48','2026 SE 35–2027 SE 12','13 diciembre 2026','2018–2025','2015–2025 según serie','Escenario 2023']
checks=[];dic=[]
for (name,b),period in zip(frames.items(),ranges):
 keys={'semanal':W,'prospectivo':W,'insumos_mcda':['codigo'],'ambiente':['codigo','peligro'],'encuestas':K+['encuesta','indicador'],'sensibilidad':K+['version_tb','escenario']}.get(name,K)
 assert not b.duplicated(keys).any() and b.codigo.nunique()==25
 b=b.sort_values(keys).copy();b.codigo=b.codigo.map('{:02d}'.format)
 b.to_csv(O/(name+'.csv'),index=False,encoding='utf-8-sig',float_format='%.12g')
 check=p.read_csv(O/(name+'.csv'),dtype={'codigo':str})
 assert check.shape==b.shape and check.codigo.str.len().eq(2).all() and not check.duplicated(keys).any()
 checks.append([name,period,len(b),len(b.columns),' + '.join(keys)])
 for k in b:
  label,unit,fm,use,dr,origin=meta[k]
  if k in ['incidencia','tasa_se','tasa_pico_4s','presion']:origin+=' + población TB'
  if name=='prospectivo' and k=='clima_estado':origin='clima_semanal_reconstruido.csv'
  if name=='sensibilidad':
   if k in ['casos','incidencia']:use='Consultar escenario. La sustitución por cero es solo de sensibilidad.'
   if 'tb_estricto' in origin:origin='tb_fuente.csv o tb_estricto.csv según version_tb'
  if k=='poblacion':unit='personas'
  if k in ['pct_exito_tto','pct_abandono_tto']:use='Sin dato para 2025. No promediar tasas para estimar el total nacional.'
  per=period
  if 'anio' in b and b[k].notna().any():
   years=b.loc[b[k].notna(),'anio'];per=f'{years.min()}–{years.max()}'
  dic.append([name,k,label,unit.strip(),fm,origin,per,dr,use,int(b[k].count()),len(b)-int(b[k].count()),'Clave' if k in keys else str(b[k].dtype)])
dd=p.DataFrame(dic,columns='panel campo definicion unidad formula fuente periodo_con_dato sentido interpretacion_IA presentes vacios tipo'.split())
assert not dd.duplicated(['panel','campo']).any() and not dd.isna().any().any()
dd.to_csv(O/'diccionario_maestro.csv',index=False,encoding='utf-8-sig')
dd.to_json(O/'diccionario_IA.json',orient='records',force_ascii=False,indent=2)
p.DataFrame(checks,columns=['panel','periodo','filas','campos','clave']).to_csv(O/'controles.csv',index=False,encoding='utf-8-sig')
(O/'fuentes_sha256.json').write_text(json.dumps(inputs,indent=2,ensure_ascii=False))
assert len(w)==15550 and len(a)==350 and len(sens)==800 and len(s)==6500
assert base.previsto_4s.count()==19 and base.previsto_100mil_ref2025.count()==18
assert (pr.inferior.le(pr.previstos)&pr.previstos.le(pr.superior)).sum()==570
assert w[w.codigo==15].tmean.isna().all()
assert s[s.encuesta.str.endswith('Total')].anio.min()==2019
assert s.query("indicador=='delgadez' and anio==2025 and encuesta=='ENDES 18-59 Total'").precision.eq('Referencial').sum()==25
assert len(dd)==sum(x.shape[1] for x in frames.values())
print(len(dd),dd.campo.nunique())
page="""<!doctype html><html lang=es><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>UTB · Diccionario maestro</title><style>body{font:16px/1.5 system-ui;color:#183449;margin:3% auto;width:93%;max-width:1350px}h1,h2,b,a{color:#076458}header{background:#e9f4f1;padding:18px}section{overflow:auto;max-height:68vh}table{width:100%;border-collapse:separate;border-spacing:0;font-size:14px}td,th{padding:9px;text-align:left;border-bottom:1px solid #d2dce1;vertical-align:top}th{position:sticky;top:0;background:#183449;color:white}tr:nth-child(even){background:#f3f7fa}input,select{padding:9px;max-width:90%;margin:4px;font-size:16px}summary{cursor:pointer;font-weight:bold}code{overflow-wrap:anywhere}small{display:block}a{font-weight:600}</style><header>UTB · PERÚ / 13 DIC 2026<h1>Diccionario maestro y paneles departamentales</h1>25 territorios · 8 tablas · <a href="diccionario_maestro.csv">Diccionario CSV</a> · <a href="diccionario_IA.json">Metadatos para IA</a> · <a href="LEEME.md">Guía de uso</a></header><p>La unidad de cada fila depende de la clave. El panel histórico es un subconjunto del anual. Los escenarios de sensibilidad repiten territorios y años. Evita sumarlos entre sí.</p><section><table><tr><th>Archivo CSV<th>Periodo<th>Filas<th>Campos<th>Clave</tr>"""
for n,y,r,l,k in checks:page+=f'<tr><td><a href="{n}.csv">{n}</a><td>{y}<td>{r:,}<td>{l}<td>{k}</tr>'
page+='''</table></section><p>La tasa prospectiva usa población fija de 2025. Tumbes conserva casos previstos sin tasa validada. Las temperaturas previstas en Celsius son hipótesis de conversión. Los vacíos incluyen periodos fuera de cobertura y exclusiones de calidad.</p><h2>Consultar campos</h2><select id="pan" aria-label="Panel"><option value="">Todos los paneles</option>'''+''.join(f'<option>{k}</option>' for k in frames)+'''</select><input id="query" placeholder="Buscar indicador o fuente"><b id="total"></b><section><table><thead><tr><th>Panel y campo<th>Definición y unidad<th>Cálculo y fuente<th>Interpretación<th>Con dato / filas</thead><tbody id="list">'''
for n,k,l,u,f,o,y,dr,tip,yes,no,t in dic:
 n,k,l,u,f,o,y,dr,tip,t=map(lambda x:html.escape(str(x)),[n,k,l,u,f,o,y,dr,tip,t])
 page+=f'<tr data-p="{n}"><td>{n}<br><code>{k}</code><small>{t}</small><td><b>{l}</b><br>{u}<td>{f}<small>{o} · {y}</small><td>{dr}<br>{tip}<td>{yes} / {yes+no}</tr>'
page+='''</tbody></table></section><script>const sel=document.getElementById('pan'),q=document.getElementById('query'),norm=s=>s.normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase();function show(){let c=0;for(let r of document.querySelectorAll('#list tr')){r.hidden=(sel.value&&sel.value!=r.dataset.p)||!norm(r.textContent).includes(norm(q.value));if(!r.hidden)c++}document.getElementById('total').textContent=c+' definiciones'}q.oninput=sel.onchange=show;show()</script></html>'''
(O/'Diccionario.html').write_text(page)
dims=[
('Presión de dengue',25,'observado_100mil_ref2025 previsto_100mil_ref2025','Mayor','Usar una ventana por escenario. Nunca sumar observado y previsto.'),
('Carga de TB',15,'diagnostico_2025','Mayor','Tasa registrada, condicionada por detección.'),
('Desempeño de TB',20,'captacion_2025 examen_2025 contactos_2025 delta_captacion_pp delta_examen_pp delta_contactos_pp','Menor','Nivel y cambio son alternativas. Evitar contar dos veces la misma actividad.'),
('Capacidad sanitaria',15,'medicos_10mil_ref2025 enfermeros_10mil_ref2025','Menor','Personal de primer nivel, no horas exclusivas de TB.'),
('Vulnerabilidad social',10,'hacinamiento_2025 pobreza_2025 extrema_2025 nbi_2025','Mayor','Revisar solapamiento. NBI incluye hacinamiento.'),
('Nutrición',5,'delgadez_2025','Mayor, experimental','Todos los CV superan el 15 %. Excluir del puntaje principal hasta validar precisión.'),
('Exposición ambiental',10,' '.join(k for k in base if k.endswith('_2023')),'Mayor','Alternar supuestos, sin sumar mínimos y máximos.')]
assert sum(i[1] for i in dims)==100
rel=[]
dd['dimension_mcda']='';dd['calidad_consultar']='';dd['version']='UTB 2026-12-13'
for dim,peso,campos,sentido,nota in dims:
 for k in campos.split():
  rel.append([dim,peso,k,sentido,base[k].count(),nota])
  dd.loc[(dd.panel=='insumos_mcda')&(dd.campo==k),'dimension_mcda']=dim
for i,r in dd.iterrows():
 fields=frames[r.panel].columns
 opts=['calidad_'+r.campo,'campos_en_revision','estado_tb','registro','estado_modelo','clima_estado','sin_registros','version_tb','escenario','precision','cv','poblacion_sin_nivel','calidad_delgadez_2025','campos_en_revision_2025','con_modelo_2026_27']
 dd.at[i,'calidad_consultar']=' | '.join(x for x in opts if x in fields and x!=r.campo)
dd.to_csv(O/'diccionario_maestro.csv',index=False,encoding='utf-8-sig')
dd.to_json(O/'diccionario_IA.json',orient='records',force_ascii=False,indent=2)
p.DataFrame(rel,columns=['dimension','peso_dimension_pct','campo','prioridad','presentes_de_25','regla']).to_csv(O/'criterios_mcda.csv',index=False,encoding='utf-8-sig')
(O/'Diccionario.html').write_text(page.replace(' · <a href="LEEME.md">',' · <a href="criterios_mcda.csv">Criterios MCDA</a> · <a href="LEEME.md">'))
