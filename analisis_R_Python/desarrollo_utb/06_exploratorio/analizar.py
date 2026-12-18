from pathlib import Path
import pandas as pd,numpy as np,json,hashlib,unicodedata
O=Path(__file__).resolve().parent
P=O.parent/'05_paneles'
files={}
def read(f):
 p=P/(f+'.csv');files[p.name]=hashlib.sha256(p.read_bytes()).hexdigest()
 return pd.read_csv(p,dtype={'codigo':str})
def save(df,f):
 df.to_csv(O/(f+'.csv'),index=False,encoding='utf-8-sig',float_format='%.10g')
a=read('historico_tb')
b=read('insumos_mcda')
s=read('sensibilidad')
w=read('semanal')
p=read('prospectivo')
n=read('encuestas')
assert len(a)==200 and len(b)==25 and not a.duplicated(['codigo','anio']).any()
keys=['captacion','examen','contactos','diagnostico','tpi']
summary=[]
for y,g in a.groupby('anio'):
 for k in keys+['incidencia','sr_100mil','atenciones_100mil','baciloscopias_100mil','enfermeria_10mil','pobreza','hacinamiento','delgadez','obesidad']:
  v=g[k].dropna()
  summary.append([y,k,len(v),v.min(),v.quantile(.25),v.median(),v.quantile(.75),v.max()])
summary=pd.DataFrame(summary,columns=['anio','indicador','n','min','p25','mediana','p75','max'])
save(summary,'resumen_anual')
# Contraste pareado por territorio. Exigir cinco años completos y dos bloques sin solapamiento.
pairs=[]
for (ver,esc,d),g in s.groupby(['version_tb','escenario','codigo']):
 for window,t in [('2018–2025',g),('Sin 2020–2021',g[~g.anio.isin([2020,2021])]),('Hasta 2024',g[g.anio<2025])]:
  for k in keys:
   h=t.dropna(subset=[k,'incidencia']).sort_values(['incidencia','anio'])
   if len(h)<5 or h.incidencia.iloc[1]>=h.incidencia.iloc[2] or h.incidencia.iloc[-3]>=h.incidencia.iloc[-2]:continue
   lo,hi=h.head(2),h.tail(2)
   pairs.append([ver,esc,window,k,d,g.departamento.iloc[0],len(h),'/'.join(map(str,lo.anio)), '/'.join(map(str,hi.anio)),lo.incidencia.mean(),hi.incidencia.mean(),lo[k].mean(),hi[k].mean(),hi[k].mean()-lo[k].mean()])
pairs=pd.DataFrame(pairs,columns=['version','escenario','periodo','indicador','codigo','departamento','anios_validos','anios_menor','anios_mayor','inc_menor','inc_mayor','media_menor','media_mayor','diferencia'])
save(pairs,'contrastes_departamentales')
res=pairs.groupby(['version','escenario','periodo','indicador']).diferencia.agg(n='size',menor=lambda x:(x<0).sum(),p25=lambda x:x.quantile(.25),mediana='median',p75=lambda x:x.quantile(.75)).reset_index()
save(res,'sensibilidad_exploratoria')
main=pairs.query("version=='estricta' and escenario=='observados' and periodo=='2018–2025'")
print(res.query("version=='estricta' and escenario=='observados'").round(3).to_string(index=False))
print(main[main.indicador=='captacion'][['departamento','anios_mayor','diferencia']].round(2).to_string(index=False))
# Perfil y comparación estacional sobre cuatro semanas con registros.
seas=w.query('44<=se<=47 and anio>=2021').groupby(['codigo','anio']).casos.sum(min_count=4).unstack()
assert np.allclose(seas[2026],b.sort_values('codigo').observado_4s,equal_nan=True)
ref=seas.loc[:,2021:2025]
seas['n_temporadas']=ref.count(axis=1)
seas['mediana_21_25']=ref.median(axis=1).where(seas.n_temporadas>=3)
seas['razon_2026']=seas[2026]/seas.mediana_21_25
save(seas.reset_index(),'dengue_se44_47')
b=b.merge(seas.iloc[:,-3:].reset_index(),on='codigo',validate='1:1')
for k in keys:
 z=a[a.anio.between(2022,2024)].groupby('codigo')[k]
 b['ref_'+k]=b.codigo.map(z.median().where(z.count()==3))
for k in keys[:3]:
 assert np.allclose(b[k+'_2025']-b['ref_'+k],b['delta_'+k+'_pp'],equal_nan=True,atol=1e-8)
cols=['delta_'+k+'_pp' for k in keys[:3]]
b['procesos_con_descenso']=(b[cols]<0).sum(axis=1).where(b[cols].notna().all(axis=1))
print(b.loc[b.procesos_con_descenso==3,'departamento'].tolist(),b.procesos_con_descenso.count())
print(b.nlargest(5,'observado_4s')[['departamento','observado_4s','mediana_21_25','razon_2026']])
print('suma',b.observado_4s.sum(),b.previsto_4s.sum(),b.razon_2026.count())
# Tendencias de capacidad y captación con base fija 2019 y 2025
base=a[a.anio.isin([2019,2025])].pivot(index='codigo',columns='anio',values=['captacion','sr_identificados','atenciones_mayores_15'])
base.columns=[f'{k}_{y}' for k,y in base.columns]
base=base.dropna().copy()
for k in ['sr_identificados','atenciones_mayores_15']:
 base['var_pct_'+k]=100*(base[k+'_2025']/base[k+'_2019']-1)
base['cambio_captacion']=base.captacion_2025-base.captacion_2019
print(len(base),base.cambio_captacion.median(),(base.cambio_captacion<0).sum(),base.filter(like='var_pct').median())
save(base.reset_index().merge(b[['codigo','departamento']],on='codigo'),'captacion_2019_2025')
b=b.merge(n.query("anio==2025 and encuesta=='ENDES 18-59 Total' and indicador=='delgadez'")[['codigo','inf95','sup95','cv']].rename(columns={'inf95':'delgadez_li','sup95':'delgadez_ls','cv':'delgadez_cv'}),on='codigo',validate='1:1')
save(b,'perfil_25')
print(b[b.codigo.isin(['25','08','11','22'])][['departamento','captacion_2025','ref_captacion','contactos_2025','ref_contactos','examen_2025','ref_examen']])
# Cambios interanuales sin saltar años sin registros
change=a.sort_values(['codigo','anio']).copy()
for k in ['incidencia','presion','sr_identificados','atenciones_mayores_15']+keys:
 change['dif_'+k]=change.groupby('codigo')[k].diff()
change=change[change.anio>2018].copy()
change['direccion']=np.select([change.dif_incidencia>0,change.dif_incidencia<0,change.dif_incidencia==0],['Aumento','Descenso','Sin cambio'],'Sin par')
save(change[['codigo','departamento','anio','direccion']+list(change.filter(regex='^dif_').columns)],'cambios_anuales')
for sub in [change,change[~change.anio.isin([2020,2021,2022])]]:
 print(sub.groupby('direccion').dif_captacion.agg(['count','median',lambda x:(x<0).sum()]))
# Contexto climático de las semanas observadas
cl=w.query('anio>=2021 and 44<=se<=47').groupby(['codigo','anio']).agg(temp=('tmean','mean'),lluvia=('ptot','sum'),humedad=('humr','mean'),nt=('tmean','count'),nl=('ptot','count'),nh=('humr','count'),dias=('n_dias','sum')).reset_index()
for k,l in [('temp','nt'),('lluvia','nl'),('humedad','nh')]:
 cl.loc[(cl[l]!=4)|(cl.dias!=28),k]=np.nan
clim=cl.query('anio==2026')[['codigo','temp','lluvia','humedad']].merge(cl.query('anio<2026').groupby('codigo')[['temp','lluvia','humedad']].median().add_suffix('_ref'),on='codigo')
save(clim.merge(b[['codigo','departamento']],on='codigo'),'clima_44_47')
b=b.merge(clim,on='codigo',validate='1:1')
obs=w.query('anio==2026 and 44<=se<=47').groupby('codigo')[['confirmados','probables']].sum(min_count=4)
b=b.merge(obs,on='codigo',validate='1:1')
b=b.merge(a.query('anio==2025')[['codigo','obesidad','calidad_obesidad','calidad_hacinamiento','calidad_pobreza','calidad_extrema','calidad_nbi','tpi','casos_nuevos','sr_identificados','atenciones_mayores_15','baciloscopias_dx']],on='codigo',validate='1:1')
save(b,'perfil_25')
print(b.nlargest(5,'observado_4s')[['departamento','confirmados','probables']])
print(b[['confirmados','probables']].sum())
print(b.loc[b.procesos_con_descenso==3,['departamento','ref_contactos','contactos_2025']])
print(b.nlargest(4,'diagnostico_2025')[['departamento','diagnostico_2025']])
print(b.nsmallest(4,'enfermeros_10mil_ref2025')[['departamento','enfermeros_10mil_ref2025']])
# Sensibilidad a clasificación de casos y tendencia secular
q=w.query('2018<=anio<=2025').groupby(['codigo','anio']).confirmados.sum(min_count=1).reset_index()
x=a.merge(q,on=['codigo','anio'],validate='1:1')
x['inc_c']=1e5*x.confirmados/x.poblacion
def extreme(t,idx):
 t=t.dropna(subset=[idx,'captacion']).sort_values([idx,'anio'])
 if len(t)<5 or t[idx].iloc[1]>=t[idx].iloc[-2]:return np.nan
 return t.tail(2).captacion.mean()-t.head(2).captacion.mean()
cf=pd.DataFrame([[g.departamento.iloc[0],extreme(g,'incidencia'),extreme(g,'inc_c')] for _,g in x.groupby('codigo')],columns=['departamento','diferencia_CP','diferencia_C'])
save(cf,'confirmados_sensibilidad')
print(cf.describe(),(cf.iloc[:,1:]<0).sum())
print('altos',main.query("indicador=='captacion'").anios_mayor.str.split('/').explode().value_counts())
print(b.nlargest(4,'previsto_4s')[['departamento','previsto_4s']])
print(b.query('codigo=="22"')[['previsto_100mil_ref2025','enfermeros_10mil_ref2025']])
# Exportación autónoma
gfile=P.parent.parent/'analisis_utb/peru.geojson'
files[gfile.name]=hashlib.sha256(gfile.read_bytes()).hexdigest()
def norm(v):return unicodedata.normalize('NFD',v.upper()).encode('ascii','ignore').decode().strip()
geo={}
for f in json.loads(gfile.read_text())['features']:
 prop=f['properties'];k=prop['FIRST_IDDP'];assert norm(prop['NOMBDEP'])==norm(b.loc[b.codigo==k,'departamento'].iloc[0])
 polys=f['geometry']['coordinates']
 if f['geometry']['type']=='Polygon':polys=[polys]
 geo[k]=''.join('M'+' '.join('%.2f,%.2f'%((x+82)*20,-y*20+4) for x,y in ring)+'Z' for poly in polys for ring in poly)
assert len(geo)==25
def records(x):return json.loads(x.to_json(orient='records',double_precision=7))
trend=w[(w.inicio>='2026-07-05')&(w.inicio<='2026-11-22')][['codigo','inicio','se','casos','confirmados','probables']].copy()
pred=p[p.fase=='Futura'][['codigo','inicio','se','previstos','inferior','superior']].copy()
obj=dict(geo=geo,B=records(b),A=records(a[['codigo','anio','casos','incidencia','captacion','examen','contactos','diagnostico','tpi','sr_identificados','atenciones_mayores_15','casos_nuevos','baciloscopias_dx','pobreza','hacinamiento','enfermeria_10mil','obesidad','campos_en_revision']]),M=records(main),S=records(summary),R=records(res),W=records(trend),P=records(pred))
(O/'fuentes.json').write_text(json.dumps(files,indent=2))
if (O/'plantilla.html').exists():
 (O/'Informe_UTB.html').write_text((O/'plantilla.html').read_text().replace('/*RESULTADOS*/',json.dumps(obj,ensure_ascii=False,separators=(',',':'))))
assert len(main)==100 and len(b)==25
assert len(main.query("indicador=='captacion' and diferencia<0"))==14
assert b.loc[b.procesos_con_descenso==3,'codigo'].tolist()==['08','11','25']
assert b.observado_4s.sum()==47328 and b.previsto_4s.sum()==9143
assert np.allclose(b.confirmados+b.probables,b.observado_4s,equal_nan=True)
save(a[['codigo','departamento','anio','incidencia','casos','poblacion','sr_identificados','atenciones_mayores_15','captacion','examen','contactos','diagnostico','tpi','campos_en_revision']],'serie_departamental')
