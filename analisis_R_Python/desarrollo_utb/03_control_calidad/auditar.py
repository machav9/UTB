from pathlib import Path
import pandas as pd,glob,json,unicodedata,collections
O=Path(__file__).resolve().parent
def save(a,f):a.to_csv(O/(f+'.csv'),index=False,encoding='utf-8-sig')
def read(f,**kw):return pd.read_excel(glob.glob(f)[0],**kw)
def norm(s):return unicodedata.normalize('NFD',str(s).strip().upper()).encode('ascii','ignore').decode()
names='Amazonas|Áncash|Apurímac|Arequipa|Ayacucho|Cajamarca|Callao|Cusco|Huancavelica|Huánuco|Ica|Junín|La Libertad|Lambayeque|Lima|Loreto|Madre de Dios|Moquegua|Pasco|Piura|Puno|San Martín|Tacna|Tumbes|Ucayali'.split('|')
codes={norm(n):i for i,n in enumerate(names,1)}
def dc(s):return codes[norm(s)]
D=range(1,26);rows=[]
def add(f,v,d,y,x,state='',n=None,N=1,note=''):
 d=int(d);assert d in D
 if n is None:n=int(pd.notna(x))
 rows.append([f,v,'%02d'%d,names[d-1],int(y),state or ('Disponible' if n==N else 'Parcial' if n else 'Sin dato'),n,N,x,note])
def check(a,keys):
 assert not a.duplicated(keys).any(),keys
a=read('Base*');check(a,['departamento','anio']);assert len(a)==200
q=read('Base*',sheet_name=2);q=q[q.Estado=='Pendiente'];save(q,'alertas_TB')
flags={}
for r in q.values:
 for v in r[2].split(' / '):flags[r[0],r[1],v]=r[4]
for r in a.to_dict('records'):
 d=dc(r['departamento']);y=r['anio']
 for v in a.columns[2:-2]:
  note=flags.get((r['departamento'],y,v),'')
  add('TB principal',v,d,y,r[v],('Sin dato' if pd.isna(r[v]) else 'Revisar' if note else 'Cierre pendiente' if y==2025 else ''),note=note)
 for v,i,j in [('captacion',4,3),('examen_SR',5,4),('contactos',13,12),('TPI_censados',15,14)]:
  b,c=a.columns[i],a.columns[j];assert 0<=r[b]<=r[c] and r[c]>0
  add('TB derivada',v,d,y,100*r[b]/r[c],'Revisar' if any((r['departamento'],y,k) in flags for k in [b,c]) else 'Cierre pendiente' if y==2025 else '',note='100 × '+b+' / '+c)
b=read('Poblacion*',header=3)
for r in b.values:
 d=codes.get(norm(r[0]),{'PROV. CONST. DEL CALLAO':7,'DEPARTAMENTO DE LIMA 1/':15}.get(norm(r[0])))
 if d:
  for y,x in zip(b.columns[1:],r[1:]):
   if str(y).isdigit() and int(y)>=2013:add('TB histórica','notificados',d,y,pd.to_numeric(x,errors='coerce'))
for k,s in list(pd.read_excel(glob.glob('RRHH*')[0],sheet_name=None,header=3).items())[1:10]:
 for r in s.values[:25]:
  for y,x in zip(s.columns[1:13],r[1:13]):
   add('RRHH',k,dc(r[0]),str(y)[:4],pd.to_numeric(x,errors='coerce'),'Corte parcial' if '(' in str(y) and pd.notna(x) else '',note=y)
for r in pd.read_csv('nutricion/estimaciones.csv').itertuples():
 add('Nutrición · '+r.fuente,r.indicador,r.d,r.anio,r.valor,'' if r.precision=='CV ≤ 15%' else r.precision,note=f'n={r.n} · CV={r.cv:.2f}% · {r.peso}')
for r in pd.read_csv('enaho_anual.csv',sep=';').query("nivel=='departamento'").to_dict('records'):
 for k in list(r)[9:]:
  if not k.endswith('estado'):add('ENAHO anual',k,r['codigo'],r['anio'],r[k])
for r in pd.read_csv('analisis_utb/panel.csv').itertuples():
 for k in ('tos','deficit','n_tos'):add('Panel anterior',k,dc(r.departamento),r.anio,getattr(r,k),'Solo muestra' if k=='tos' and r.proporcion_muestral else '')
for r in pd.read_csv('nutricion/validacion.csv').itertuples():add('FGT · contraste previo','pobreza oficial',r.d,r.anio,r.oficial,note='Diferencia '+str(r.diferencia))
def cases(f):
 t=pd.read_csv(O/(f+'.xlsx.agregado.csv'));assert t.se.between(1,53).all()
 if f.startswith('cas'):assert (t.nombre.map(dc)==t.codigo).all()
 return t.groupby(['anio','codigo','se','tipo']).n.sum()
u=cases('casos_dengue');v=cases('degnue_2026')
diff=pd.concat([u.loc[[2026]].rename('historico'),v.rename('detalle')],axis=1).fillna(0)
diff['diferencia']=diff.historico-diff.detalle;save(diff.reset_index(),'contraste_2026')
print('2026',len(diff),diff.diferencia.abs().sum(),flush=True)
old=pd.read_csv('analisis_utb/dengue.csv');old.d=old.d.map(dc)
assert u.loc[2015:2025].groupby(level=[0,1]).sum().sort_index().equals(old.set_index(['anio','d']).dengue.sort_index())
for src,z in [('Dengue histórico',u),('Dengue contraste',v)]:
 for y in z.index.levels[0]:
  g=z.loc[y];n=g.groupby(level=0).sum();w=g.reset_index().groupby('codigo').se.nunique()
  for d in D:
   add(src,'casos C y P',d,y,n.get(d),'Sin registros' if d not in n else 'Corte parcial' if y==2026 else '',note=f'{w.get(d,0)} semanas con casos. No mide cobertura de notificación.')
f=read('pronosticos*',header=1);f.columns=['y','m','w','d','casos','inferior','superior'];f.d=f.d.map(dc)
check(f,['y','w','d']);assert len(f)==570 and f.d.nunique()==19
print('pron',f.groupby('y').w.agg(['min','max','nunique']),flush=True)
outscope=set(D)-set(f.d);print(outscope)
bad=f[~((f.inferior>=0)&(f.inferior<=f.casos)&(f.casos<=f.superior))];save(bad,'intervalos_revision')
for y,g in f.groupby('y'):
 for d in D:
  for k in f.columns[-3:]:
   x=g[g.d==d][k];skip=d in outscope
   add('Dengue previsto',k,d,y,None,'Fuera del modelo' if skip else 'Revisar' if d in set(bad[bad.y==y].d) else '',x.count(),0 if skip else g.w.nunique(),'Historial insuficiente para el modelo aplicado' if skip else 'SE %d–%d'%(g.w.min(),g.w.max()))
e=pd.read_csv('tb_eess.csv',sep=';',low_memory=False);e['d']=e.diresa.map(lambda x:15 if x.startswith('LIMA') else dc(x))
for d,g in e.groupby('d'):
 for k in ['codigo_renaes','categoria','red','longitud','latitud','id_ubigeo']:add('Directorio EESS',k,d,0,None,n=g[k].count(),N=len(g),note='Sin año de referencia verificado')
print('directorio',len(e),e[['longitud','latitud']].isna().sum(),flush=True)
for i,src in [(1,'Movimientos en masa'),(2,'Inundación')]:
 b=read('CENEPRED/2_excel/Tabla '+str(i)+'*',sheet_name=0);b=b.iloc[:,[0,6,8]];b.columns=['dep','pop','nivel'];print(src,b.nivel.value_counts(),set(b.dep.map(norm))-set(codes),flush=True)
 b['d']=b.dep.map(lambda x:codes.get(norm(x)));b['pop']=pd.to_numeric(b['pop'],errors='coerce')
 for d in D:
  g=b[b.d==d];p=g['pop'].sum()
  add('CENEPRED',src,d,2023,100*g.loc[g.nivel.map(norm).isin(['ALTO','MUY ALTO']),'pop'].sum()/p if p else None,n=g[g.nivel!='Sin data'][['nivel','pop']].dropna().shape[0],N=len(g),note='% de población en niveles alto o muy alto sobre población tabulada')
print('clima',flush=True)
def climate(b,src,vs,unit):
 print(src,len(b),b.tmean.min(),b.tmean.max(),b[vs].isna().sum().to_dict(),flush=True)
 check(b,['y','t',unit])
 for y,g in b.groupby('y'):
  periods=g.t.nunique()
  for d,h in g.groupby('d'):
   areas=h[unit].nunique();N=periods*areas
   for k in vs:
    obs=h[k].count();note=f'{periods} periodos × {areas} unidades con presencia en el archivo'
    status=''
    if obs==N:
     if d==15 and src=='Clima histórico':status='Lima por integrar'
     elif 'histórico' in src and y in [1980,2026]:status='Corte parcial'
     elif k.startswith('t') and src!='Clima histórico':status='Validar escala'
    add(src,k,d,y,None,status,obs,N,note)
a=read('clima*');a['y']=a.ano;a['t']=a.semana;a['d']=a.departamento.map(lambda x:15 if x=='LIMA METROPOLITANA' else dc(x))
climate(a,'Clima histórico',['tmean','tmax','tmin','rdiu','humr','ptot','n_dias'],'departamento')
for file in sorted(glob.glob('pronostico_6*.csv')):
 b=pd.read_csv(file);district='depa' not in file
 b['y']=b.anio_epi if 'anio_epi' in b else b.fecha.str[:4].astype(int)
 b['t']=b.semana_epi if 'semana_epi' in b else b.fecha
 b['d']=b.ubigeo//10000 if district else b.departamen.map(dc)
 climate(b,'Clima previsto '+('por UBIGEO ' if district else 'departamental ')+('semanal' if 'semanal' in file else 'diario'),['tmean','tmax','tmin','prcp'],'ubigeo' if district else 'departamen')
m=pd.DataFrame(rows,columns=['fuente','variable','codigo','departamento','anio','estado','presentes','esperados','valor','nota'])
keys=['fuente','variable','anio','codigo'];check(m,keys)
print(m.groupby('fuente').size(),m.estado.value_counts(),flush=True)
save(m.sort_values(keys),'disponibilidad')
save(m.pivot(index=keys[:-1],columns='departamento',values='estado').reset_index(),'matriz_25')
save(m.groupby(['fuente','variable','estado']).size().rename('celdas').reset_index(),'resumen')
save(m.query("estado=='Sin registros' and 2018<=anio<=2025"),'dengue_sin_registros')
print(m.groupby(keys[:-1]).size().value_counts())
