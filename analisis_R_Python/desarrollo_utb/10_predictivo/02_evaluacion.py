import pandas as pd,numpy as np,json,hashlib
from pathlib import Path
def save(d,n):d.to_csv(n+'.csv',index=False,encoding='utf-8-sig',float_format='%.10g')
a=pd.read_csv('predicciones.csv',dtype={'codigo':str})
assert (a.corte+1==a.evaluacion).all()
metrics=[];curves=[];tops=[]
for (mode,model,y),g in a.groupby(['variante','modelo','evaluacion']):
 z=g.dropna(subset=['evento']).sort_values('orden',ascending=False)
 e=z.evento.to_numpy();p=z.probabilidad.to_numpy();n=len(e);m=e.sum()
 assert 0<m<n and (z.entrenamiento==len(a.query('variante==@mode and modelo==@model and evaluacion<@y').dropna(subset=['evento']))+ (30 if mode=='anual' else 17)).all()
 ids=np.r_[np.flatnonzero(np.diff(z.orden)),n-1]
 tp=np.cumsum(e)[ids];fp=ids+1-tp
 tpr=tp/m;fpr=fp/(n-m);precision=tp/(tp+fp)
 auc=np.trapezoid(np.r_[0,tpr],np.r_[0,fpr]);ap=np.dot(precision,np.diff(np.r_[0,tpr]))
 assert abs(auc-((z.orden.rank()*z.evento).sum()-m*(m+1)/2)/m/(n-m))<1e-8
 for x,y1,pr in zip(np.r_[0,fpr],np.r_[0,tpr],np.r_[1,precision]):curves.append([mode,model,y,x,y1,pr])
 metrics.append([mode,model,y,g.entrenamiento.iloc[0],len(g),n,m,m/n,p.mean(),auc,ap,np.mean((p-e)**2)])
 if model!='Base':
  for k in [3,5,10]:
   if len(g)<k:continue
   sel=z.puesto<=k
   h=z.loc[sel,'evento'].sum()
   tops.append([mode,model,y,k,sel.sum(),h,m,n])
met=pd.DataFrame(metrics,columns='variante modelo anio entrenamiento predichos n eventos frecuencia pronostico auc ap brier'.split())
save(met,'por_anio')
t=pd.DataFrame(tops,columns='variante modelo anio k verificados aciertos eventos n'.split())
t['sensibilidad']=t.aciertos/t.eventos;t['vpp']=t.aciertos/t.verificados
save(t,'top_por_anio')
u=t.groupby(['variante','modelo','k']).agg(cortes=('anio','size'),verificados=('verificados','sum'),aciertos=('aciertos','sum'),eventos=('eventos','sum'),n=('n','sum')).reset_index()
u['sensibilidad']=u.aciertos/u.eventos;u['vpp']=u.aciertos/u.verificados;u['especificidad']=1-(u.verificados-u.aciertos)/(u.n-u.eventos)
save(u,'top_resumen')
cur=pd.DataFrame(curves,columns='variante modelo anio fpr sensibilidad precision'.split())
save(cur,'curvas')
summary=[]
for (mode,model),g in met.groupby(['variante','modelo']):
 for label,q in [('Completa',g),('Sin 2022',g[g.anio!=2022]),('Sin 2025',g[g.anio!=2025])]:
  summary.append([mode,model,label,q.n.sum(),q.eventos.sum(),q.auc.mean(),q.ap.mean(),np.average(q.brier,weights=q.n),np.average(q.pronostico,weights=q.n),q.eventos.sum()/q.n.sum()])
r=pd.DataFrame(summary,columns='variante modelo periodo n eventos auc_media ap_media brier prob_media frecuencia'.split())
save(r,'comparacion')
v=a.dropna(subset=['evento']).copy()
v['banda']=pd.cut(v.probabilidad,[0,.2,.4,.6,.8,1])
cal=v.groupby(['variante','modelo','banda'],observed=True).agg(n=('evento','size'),media=('probabilidad','mean'),observada=('evento','mean')).reset_index()
save(cal,'calibracion')
print(r.query("periodo=='Completa'").round(3).to_string(index=False))
print(met.query("modelo=='Ridge' and variante=='anual'").round(3).to_string(index=False))
print(u.query("modelo in ['MCDA','Ridge','Procesos'] and variante=='anual'").round(3).to_string(index=False))
