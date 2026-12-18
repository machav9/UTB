import json,csv,hashlib,unicodedata
from pathlib import Path
O=Path(__file__).resolve().parent
def read(path):
 with path.open(encoding='utf-8-sig') as f:return list(csv.DictReader(f))
def val(v):
 if not v:return None
 if v in ['True','False']:return v=='True'
 try:return float(v)
 except:return v
A=O.parent/'05_paneles/insumos_mcda.csv';T=O.parent/'04_resolucion/tb_fuente.csv';G=O.parent.parent/'analisis_utb/peru.geojson'
raw={int(r['codigo']):r for r in read(T) if r['anio']=='2025'}
V=O/'vivienda_2025.csv'
details=read(V)
data=[]
for r in read(A):
 x={k:val(v) for k,v in r.items()};x['codigo']=r['codigo']
 t=raw[int(r['codigo'])];assert x['departamento']==t['departamento']
 for k in ('captacion','examen','contactos','diagnostico','poblacion'):x[k+'_orig']=val(t[k])
 for s in ('observado','previsto'):
  x[s+'_orig']=1e5*x[s+'_4s']/x['poblacion_orig'] if x[s+'_4s']!=None else None
 for k in ('medicos','enfermeros'):x[k+'_orig']=1e4*x[k+'_primer_nivel_2026']/x['poblacion_orig']
 for v in details:
  if int(v['d'])==int(x['codigo']):
   for k in ['valor','precision','inf95','sup95','cv']:x[v['indicador']+'_'+k]=val(v[k])
 assert abs(x['nbi_valor']-x['nbi_2025'])<1e-6 and abs(x['NBI2_valor']-x['hacinamiento_2025'])<1e-6
 assert x['vivienda_valor']<=x['nbi_valor']+1e-8
 data.append(x)
assert len(data)==25 and sum(r['con_modelo_2026_27'] for r in data)==19
geo={}
for f in json.loads(G.read_text())['features']:
 k=f['properties']['FIRST_IDDP'];polys=f['geometry']['coordinates']
 if f['geometry']['type']=='Polygon':polys=[polys]
 geo[k]=''.join('M'+' '.join('%.2f,%.2f'%((x+82)*20,-y*20+4) for x,y in ring)+'Z' for poly in polys for ring in poly)
assert sorted(geo)==sorted(r['codigo'] for r in data)
(O/'datos.json').write_text(json.dumps(dict(data=data,geo=geo,huellas={p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in (A,T,G,V)}),ensure_ascii=False))
