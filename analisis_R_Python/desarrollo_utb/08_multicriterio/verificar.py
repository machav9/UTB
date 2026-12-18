import json,pandas as pd,numpy as np
from pathlib import Path
root=Path(__file__).resolve().parent
d=pd.DataFrame(json.loads((root/'datos.json').read_text())['data']).set_index('codigo')
for h in ('observado','previsto'):
 f=pd.read_csv(root/('prioridad_'+h+'.csv'),dtype={'codigo':str}).set_index('codigo')
 groups=[[h+'_100mil_ref2025'],['diagnostico_2025'],['captacion_2025','examen_2025','contactos_2025'],['medicos_10mil_ref2025','enfermeros_10mil_ref2025'],['pobreza_2025','hacinamiento_2025'],['delgadez_2025'],['inundacion_pct_solo_clasificados_2023','movimientos_pct_solo_clasificados_2023']]
 a=d.dropna(subset=sum(groups,[]))
 score=sum((a[g].rank(ascending=i not in [2,3]).mean(axis=1)-1)/(len(a)-1)*w for i,(g,w) in enumerate(zip(groups,[25,15,20,15,10,5,10])))
 assert set(f.dropna(subset=['puesto']).index)==set(a.index)
 assert np.allclose(score,f.loc[a.index,'puntaje'])
 assert score.sort_values(ascending=False).index.to_list()==list(f.dropna(subset=['puesto']).index)
 assert np.isclose(f.top5_pct.sum(),500)
 print(h,len(a),'coincidencia de puntajes y puestos')
