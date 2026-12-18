from pathlib import Path
import pandas as p,numpy as np,unicodedata,hashlib,csv
O=Path(__file__).resolve().parent
Q=O.parent/'03_control_calidad'
def save(a,f):a.to_csv(O/(f+'.csv'),index=False,encoding='utf-8-sig',float_format='%.10g')
def read(s,**kw):return p.read_excel(next(Path('.').glob(s)),**kw)
def norm(s):return unicodedata.normalize('NFD',str(s).upper().strip()).encode('ascii','ignore').decode()
huellas=dict(zip((h:=p.read_csv(Q/'huellas.csv')).archivo,h.sha256))
for f in ['Base*','pronostico_6*','pronosticos*','clima*','CENEPRED/2_excel/Tabla*','nutricion/estimaciones.csv','enaho_anual.csv','casos_dengue.xlsx','degnue_2026.xlsx']:
 for file in Path('.').glob(f):
  with file.open('rb') as r:assert hashlib.file_digest(r,'sha256').hexdigest()==huellas[str(file)]
m=p.read_csv(Q/'disponibilidad.csv')
geo=m[['codigo','departamento']].drop_duplicates().sort_values('codigo')
assert len(geo)==25
codes=dict(zip(geo.departamento.map(norm),geo.codigo))
def dep(s):return codes[norm(s)]
# Una fila por territorio y periodo. Las semanas que cruzan año pertenecen a la fecha de inicio del archivo de referencia.
for name,key in [('depa_','departamen'),('','ubigeo')]:
 a=p.read_csv('pronostico_6meses_'+name+'diario.csv',parse_dates=['fecha'])
 b=p.read_csv('pronostico_6meses_'+name+'semanal.csv',parse_dates=['fecha'])
 a['codigo']=a[key].map(dep) if name else a.ubigeo//10000
 assert not a.duplicated(['fecha',key]).any()
 a['inicio']=a.fecha-p.to_timedelta((a.fecha.dt.weekday+1)%7,unit='D')
 assert (a.tmax>=a.tmin).all()
 t=['tmean','tmax','tmin']
 g=a.groupby(['inicio',key])
 c=g[t].mean();c['dias']=g.size();c['dias_lluvia_con_dato']=g.prcp.count()
 c['lluvia_parcial']=g.prcp.sum(min_count=1)
 src=b.rename(columns={'fecha':'inicio'}).groupby(['inicio',key]).prcp.sum()
 assert c.index.equals(src.index)
 print(name,len(b),len(c),sum(b.semana_epi==0),max(abs(c.lluvia_parcial-src)),flush=True)
 assert np.allclose(c.lluvia_parcial,src)
 c['prcp']=c.lluvia_parcial.where(c.dias_lluvia_con_dato==7)
 c['temperatura_completa']=c.dias==7
 c=c.reset_index();c['anio']=c.inicio.dt.year;c['semana']=c.inicio.dt.strftime('%U').astype(int)
 assert c.semana.min()>0 and c.dias.sum()==len(a)
 if name:
  c['codigo']=c.departamen.map(dep);dept=c.copy()
  for v in t:c[v+'_C_hipotesis']=c[v]-273.15
  save(c,'clima_semanal_reconstruido')
  save(c[c.inicio.eq('2026-12-27')],'semana_52_reconstruida')
 else:
  c['codigo']=c.ubigeo//10000
  z=c.groupby(['codigo','inicio'])[t].mean().reset_index()
  z=z.merge(dept,on=['codigo','inicio'],suffixes=('_distrital','_departamental'),validate='1:1')
  for v in t:z['brecha_'+v]=z[v+'_departamental']-273.15-z[v+'_distrital']
  save(z,'contraste_escalas')
# Encuestas
e=p.read_csv('enaho_anual.csv',sep=';').query("nivel=='departamento'").copy();e.codigo=e.codigo.astype(int)
s=p.read_csv('nutricion/estimaciones.csv')
ls=[]
for v,k in [('nbi','nbi_hogares_pct'),('pobreza','pobreza_poblacion_pct'),('extrema','pobreza_extrema_poblacion_pct')]:
 x=s[s.indicador==v].merge(e[['codigo','anio',k]],left_on=['d','anio'],right_on=['codigo','anio'],validate='1:1').rename(columns={k:'enaho_anual'})
 x['diferencia']=x.valor-x.enaho_anual
 assert len(x)==275 and x.diferencia.abs().lt(1e-7).all()
 ls.append(x)
save(p.concat(ls),'social_unificado')
# TB
a=read('Base*');a['codigo']=a.departamento.map(dep)
q=p.read_csv(Q/'alertas_TB.csv');q['Año']=q['Año'].astype(int)
assert len(q)==46
log=[]
clean=a.copy()
for i,r in q.iterrows():
 d,y,k=r.iloc[:3];sub=(a.anio==y)&(a.departamento==d)
 if d=='Todos':
  log.append([i+1,d,y,k,None,None,None,'Cierre pendiente para 2025']);continue
 assert sub.sum()==1
 for v in k.split(' / '):
  hist=a[a.departamento==d].set_index('anio')[v]
  log.append([i+1,d,y,v,hist.get(y-1),hist[y],hist.get(y+1),'Excluir únicamente esta celda del escenario estricto'])
  clean.loc[sub,v]=np.nan
save(p.DataFrame(log,columns=['alerta','departamento','anio','campo','anterior','original','siguiente','decision']),'decisiones_TB')
assert len(a)==200 and len(log)==74
print('alertas',len(log),flush=True)
save(a.groupby('anio')[['tamizaje_dm_pat','casos_tb_dm','morbilidad_total']].sum().reset_index(),'contraste_dm')
for label,b in [('estricto',clean),('fuente',a)]:
 b['cierre_por_confirmar']=b.anio==2025
 for k,i,j in [('captacion',4,3),('examen',5,4),('contactos',13,12),('tpi',15,14),('diagnostico',9,2)]:
  b[k]=(100000 if k=='diagnostico' else 100)*b.iloc[:,i]/b.iloc[:,j]
 save(b,'tb_'+label)
# Dengue, una sola fuente
h=p.read_csv(Q/'casos_dengue.xlsx.agregado.csv')
v=p.read_csv(Q/'degnue_2026.xlsx.agregado.csv')
keys=['codigo','anio','se','tipo']
assert h[h.anio==2026].groupby(keys).n.sum().equals(v.groupby(keys).n.sum())
u=h.groupby(['codigo','anio']).n.sum().reset_index(name='casos')
d=geo.merge(p.DataFrame({'anio':range(2015,2027)}),how='cross').merge(u,how='left',validate='1:1')
d['sin_registros']=d.casos.isna();d['casos_supone_cero']=d.casos.fillna(0)
d['corte_parcial']=d.anio.eq(2026)
f=read('pronosticos*',header=1);f.columns=['anio','mes','se','dep','casos','inf','sup'];f['codigo']=f.dep.map(dep)
assert len(f)==570 and f.groupby('codigo').size().eq(30).all()
d['con_modelo_2026_27']=d.codigo.isin(f.codigo)
save(d,'dengue_anual');save(f,'dengue_previsto')
panel=clean.merge(d,on=['departamento','codigo','anio'],how='left',validate='1:1')
assert len(panel)==200 and panel.casos.isna().sum()==40
panel['incidencia']=1e5*panel.casos/panel.poblacion
save(panel,'panel_control')
ls=[]
for k in ['captacion','examen','contactos','tpi','diagnostico']:
 for yr,g in panel.groupby('anio'):
  ls.append([yr,k,len(g),g[k].count(),g.incidencia.count(),g[[k,'incidencia']].dropna().shape[0]])
z=p.DataFrame(ls,columns=['anio','resultado','filas','TB_con_dato','incidencia_con_dato','pares_validos'])
save(z,'cobertura_estricta');print(z.groupby('resultado').sum().iloc[:,1:],flush=True)
# Incertidumbre de la exposición territorial
ls=[]
for i,k in [(1,'movimientos'),(2,'inundacion')]:
 x=read('CENEPRED/2_excel/Tabla '+str(i)+'*',sheet_name=0).iloc[:,[0,6,8]]
 x.columns=['dep','pop','nivel'];x['codigo']=x.dep.map(dep)
 x['pop']=p.to_numeric(x['pop'],errors='coerce')
 for code,g in x.groupby('codigo'):
  known=g.nivel.isin(['Alto','Muy alto','Medio','Bajo a muy bajo'])
  hi=g.loc[g.nivel.isin(['Alto','Muy alto']),'pop'].sum()
  total=g['pop'].sum();unk=g.loc[~known,'pop'].sum()
  ls.append([k,code,len(g),g['pop'].isna().sum(),(~known).sum(),total,unk,100*hi/total,100*(hi+unk)/total,100*hi/(total-unk)])
z=p.DataFrame(ls,columns=['peligro','codigo','centros','sin_poblacion','sin_nivel','poblacion_con_dato','poblacion_sin_nivel','min_pct','max_pct','pct_solo_clasificados']).merge(geo,validate='m:1')
assert len(z)==50
save(z,'exposicion_escenarios')
print(z.groupby('peligro').sum(numeric_only=True).iloc[:,:6].to_string())
# Comparación de universos, sin estimar asociaciones
result=[]
for archivo in ['tb_fuente','tb_estricto']:
 a=p.read_csv(O/(archivo+'.csv'))
 g=a.merge(p.read_csv(O/'dengue_anual.csv'),on=['codigo','departamento','anio'],how='left',validate='1:1')
 assert len(g)==200
 for ultimo in [2024,2025]:
  for var in ['casos','casos_supone_cero']:
   for k in ['captacion','examen','contactos','diagnostico','tpi']:
    b=g[g.anio<=ultimo].dropna(subset=['poblacion',var,k])
    result.append([archivo,ultimo,var,k,len(b),b.codigo.nunique(),sum(b.groupby('codigo').size()==1)])
save(p.DataFrame(result,columns=['version','hasta','dengue','indicador','pares','territorios','territorios_con_un_solo_anio']),'sensibilidad_cobertura')
