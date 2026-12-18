from pathlib import Path
import pandas as pd,numpy as np,hashlib,json
O=Path(__file__).resolve().parent
P=O.parent/'05_paneles'
def load(f):return pd.read_csv(P/(f+'.csv'),dtype={'codigo':str})
def save(x,n):x.to_csv(O/(n+'.csv'),index=False,encoding='utf-8-sig',float_format='%.10g')
d=load('historico_tb');w=load('semanal')
env=load('ambiente').pivot(index='codigo',columns='peligro',values='pct_solo_clasificados')
sea=w[w.se.between(44,47)].groupby(['codigo','anio']).casos.sum(min_count=4).rename('casos_44_47')
d=d.merge(sea,on=['codigo','anio'],validate='1:1',how='left')
d['semanal']=1e5*d.casos_44_47/d.poblacion
v=pd.read_csv(O/'nbi_2015_2025.csv',dtype={'codigo':str}).query("indicador=='vivienda'")[['codigo','anio','valor']].rename(columns={'valor':'vivienda'})
d=d.merge(v,on=['codigo','anio'],validate='1:1')
k=['captacion','examen','contactos']
def cut(t):return d[d.anio==t].set_index('codigo').sort_index()
def score(t,mode):
 # Selección, percentiles y puestos calculados antes de abrir resultados del año siguiente.
 g=cut(t).copy()
 if mode in ('rezago','semanal_rezago'):
  old=cut(t-1)
  for col in ['diagnostico','enfermeria_10mil','medicos_10mil','pobreza','nbi','delgadez']+k:g[col]=old[col]
 exposure='semanal' if mode.startswith('semanal') else 'incidencia'
 groups={'dengue':[exposure],'carga':['diagnostico'],'desempeno':k,'capacidad':['enfermeria_10mil','medicos_10mil'],'social':['pobreza','vivienda' if mode.endswith('vivienda') else 'hacinamiento' if mode.endswith('anterior') else 'nbi']}
 weights=dict(zip(groups,[25,15,20,15,10]))
 if mode not in ('sin_nutricion','semanal_sin_nutricion','estable') and not(mode in ('rezago','semanal_rezago') and t==2019):
  groups['nutricion']=['delgadez'];weights['nutricion']=5
 if t>=2024 and mode not in ('estable','rezago','semanal_rezago'):
  g=g.join(env);groups['ambiente']=['inundacion','movimientos'];weights['ambiente']=10
 if mode.endswith('iguales'):weights={k:1 for k in groups}
 cols=sum(groups.values(),[]);ok=g[cols].notna().all(axis=1)
 out=g[['departamento']].copy()
 out['corte']=t;out['evaluacion']=t+1;out['variante']=mode;out['origen_tb']=t-int(mode in ('rezago','semanal_rezago'))
 out['faltantes']=g[cols].apply(lambda r:'|'.join(r.index[r.isna()]),axis=1)
 a=g[ok]
 assert len(a)>5 and a.anio.eq(t).all()
 for j,keys in groups.items():
  pct=(a[keys].rank(ascending=j not in ['capacidad','desempeno'])-1)/(len(a)-1)
  out['aporte_'+j]=100*weights[j]/sum(weights.values())*pct.mean(axis=1)
 out['puntaje']=out.filter(regex='^aporte').sum(axis=1,min_count=len(groups))
 out['presion']=a[exposure]
 out['puesto']=out.puntaje.rank(ascending=False,method='first')
 out['puesto_dengue']=out.presion.rank(ascending=False,method='first')
 assert out.puesto.notna().sum()==len(a)
 return out
def outcomes(t):
 a=cut(t);b=cut(t+1)
 change=b[k]-a[k];ok=change.notna().all(axis=1)
 r=change.add_prefix('delta_')
 r['caidas']=(change<0).sum(axis=1).where(ok)
 r['deterioro']=(r.caidas>=2).astype(float).where(ok)
 r['caida_captacion']=(change.captacion<0).astype(float).where(change.captacion.notna())
 r['deterioro_margen']=((change.captacion.le(-.1).astype(int)+change.examen.le(-1).astype(int)+change.contactos.le(-1).astype(int))>=2).astype(float).where(ok)
 r['perdida_captacion']=-change.captacion
 if t>=2020:
  ref=pd.concat([cut(yr)[k] for yr in range(t-2,t+1)]).groupby(level=0)
  ref3=ref.median().where(ref.count()==3)
  r['deterioro_trienal']=(b[k].lt(ref3).sum(axis=1)>=2).astype(float).where(ref3.notna().all(axis=1)&b[k].notna().all(axis=1))
 else:r['deterioro_trienal']=np.nan
 return r
scores=[]
for mode in ['semanal','anual','anterior','vivienda','sin_nutricion','iguales','estable','rezago','semanal_rezago','semanal_vivienda','semanal_anterior','semanal_iguales','semanal_sin_nutricion']:
 for t in range(2019,2025):
  ranked=score(t,mode)
  scored=ranked.join(outcomes(t))
  assert scored.puesto.equals(ranked.puesto)
  scores.append(scored.reset_index())
allrows=pd.concat(scores,ignore_index=True)
assert len(allrows)==13*6*25
save(allrows,'puestos_y_resultados')
def div(x,y):return x/y if y else np.nan
def auc(y,x):
 p=x[y==1];n=x[y==0]
 if not len(n)*len(p):return np.nan
 dif=p[:,None]-n
 return ((dif>0)+.5*(dif==0)).mean()
def met(g,event,method):
 sel='puesto' if method=='MCDA' else 'puesto_dengue'
 field='puntaje' if method=='MCDA' else 'presion'
 z=g.dropna(subset=[field,event]); y=z[event].to_numpy();x=z[field].to_numpy();pos=z[sel].le(5).to_numpy()
 tp=int(sum(pos&(y==1)));fp=int(sum(pos&(y==0)));tn=int(sum(~pos&(y==0)));fn=int(sum(~pos&(y==1)))
 return dict(n=len(z),casos=tp+fn,top5_verificados=tp+fp,vp=tp,fp=fp,vn=tn,fn=fn,sensibilidad=div(tp,tp+fn),especificidad=div(tn,tn+fp),vpp=div(tp,tp+fp),base=div(tp+fn,len(z)),auc=auc(y,x))
metrics=[];details=[]
for (mode,t),g in allrows.groupby(['variante','corte']):
 for meth in ['MCDA','Dengue']:
  for evt in ['deterioro','deterioro_margen','caida_captacion','deterioro_trienal']:
   r=met(g,evt,meth)
   metrics.append(dict(variante=mode,corte=t,evaluacion=t+1,metodo=meth,evento=evt,clasificados=g.puntaje.count(),**r))
  key='puntaje' if meth=='MCDA' else 'presion'
  z=g.dropna(subset=[key,'deterioro'])
  rho=z[key].rank().corr(z.caidas.rank()) if z.caidas.nunique()>1 else np.nan
  # Severidad por promedio de rangos de pérdidas de los tres procesos, sin mezclar unidades.
  severity=(-z[['delta_'+i for i in k]]).rank().mean(axis=1)
  order=severity.rank(ascending=False,method='first')
  ties=(severity==severity.nlargest(5).iloc[-1]).sum() if len(severity)>=5 else 0
  pred=z['puesto' if meth=='MCDA' else 'puesto_dengue']<=5
  details.append(dict(variante=mode,corte=t,metodo=meth,n=len(z),empatados_en_corte=ties,rho_caidas=rho,rho_severidad=z[key].rank().corr(severity.rank()),mayores_perdidas=(order<=5).sum(),aciertos=(pred&(order<=5)).sum(),top5_verificados=pred.sum()))
metrics=pd.DataFrame(metrics);details=pd.DataFrame(details)
save(metrics,'metricas_por_corte');save(details,'severidad')
res=[]
for (mode,meth,event),g in metrics.groupby(['variante','metodo','evento']):
 for period,z in [('Todos',g),('Sin evaluaciones 2020–21',g[g.evaluacion>=2022]),('Sin 2025',g[g.evaluacion<2025])]:
  t=z[['vp','fp','vn','fn']].sum()
  res.append(dict(variante=mode,metodo=meth,evento=event,periodo=period,clasificados=z.clasificados.sum(),n=z.n.sum(),**t.to_dict(),sensibilidad=div(t.vp,t.vp+t.fn),especificidad=div(t.vn,t.vn+t.fp),vpp=div(t.vp,t.vp+t.fp),base=div(t.vp+t.fn,z.n.sum()),auc_media=z.auc.mean(),cortes_auc=z.auc.count(),rho_media=details[(details.variante==mode)&(details.metodo==meth)&details.corte.isin(z.corte)].rho_severidad.mean() if event=='deterioro' else np.nan))
res=pd.DataFrame(res)
save(res,'validacion_resumen')
print(res.query("periodo=='Todos' and evento=='deterioro' and (metodo=='MCDA' or variante in ['semanal','anual'])").drop(columns=['periodo','evento']).round(3).to_string(index=False))
print(metrics.query("metodo=='MCDA' and variante=='semanal' and evento=='deterioro'").round(3).to_string(index=False))
# Remuestreo pareado de territorios completos; conservar puntajes y todas sus observaciones.
def boot(mode):
 a=allrows.query('variante==@mode').dropna(subset=['puntaje','deterioro'])
 rng=np.random.default_rng(14122026)
 ids=sorted(a.codigo.unique());n=len(ids)
 weights=rng.multinomial(n,[1/n]*n,size=5000)
 use=[]
 for _,g in a.groupby('corte'):
  pos=g[g.deterioro==1];neg=g[g.deterioro==0]
  if not len(pos)*len(neg):continue
  w1=weights[:,[ids.index(i) for i in pos.codigo]]
  w0=weights[:,[ids.index(i) for i in neg.codigo]]
  den=w1.sum(axis=1)*w0.sum(axis=1)
  vals=[]
  for v in ['puntaje','presion']:
   diff=pos[v].to_numpy()[:,None]-neg[v].to_numpy()
   num=np.einsum('ij,jk,ik->i',w1,1.*(diff>0)+.5*(diff==0),w0)
   vals.append(num/np.where(den,den,np.nan))
  use.append(vals)
 m=np.array(use).mean(axis=0)
 good=np.isfinite(m[0]);out=[]
 for k,v in zip(['MCDA','Dengue','Diferencia'],[m[0],m[1],m[0]-m[1]]):
  out.append([mode,k,n,len(use),good.sum(),*np.quantile(v[good],[.025,.975])])
 return out
bootres=pd.DataFrame(sum((boot(v) for v in ['semanal','anual','semanal_rezago']),[]),columns=['variante','metodo','territorios','cortes','replicas_validas','p025','p975'])
save(bootres,'incertidumbre_auc')
print(bootres.round(3))
assert allrows.groupby(['variante','corte']).size().eq(25).all()
assert (allrows.origen_tb<=allrows.corte).all() and allrows.evaluacion.eq(allrows.corte+1).all()
assert allrows.groupby(['variante','corte']).puesto.apply(lambda v:v.le(5).sum()).eq(5).all()
