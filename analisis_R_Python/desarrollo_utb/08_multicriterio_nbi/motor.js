const defaults=[25,15,20,15,10,5,10], dims=['Presión de dengue','Carga de TB','Desempeño de TB','Capacidad sanitaria','Vulnerabilidad social','Nutrición','Exposición ambiental']
const standard={w:defaults,source:'estricta',env:'pct_solo_clasificados',group:'independiente',social:'integral',performance:'nivel',seed:1234567,N:5000,span:0.5}
const sum=v=>v.reduce((a,b)=>a+b,0),normalize=v=>v.map(t=>100*t/sum(v)),mean=v=>sum(v)/v.length
function metrics(cfg,side){
 const raw=cfg.source==='original',field=k=>k+(raw?'_orig':'_2025'),m=(k,label,rev=false)=>[k,label,rev]
 return [[m(side+(raw?'_orig':'_100mil_ref2025'),'Dengue por 100.000')],[m(field('diagnostico'),'TB nueva por 100.000')],
 ['captacion','examen','contactos'].map((v,i)=>m(cfg.performance==='nivel'?field(v):'delta_'+v+'_pp',(cfg.performance==='nivel'?'':'Cambio en ')+['Captación SR','Examen de SR','Examen de contactos'][i],true)),
 ['medicos','enfermeros'].map((v,i)=>m(v+(raw?'_orig':'_10mil_ref2025'),['Médicos por 10.000','Enfermeros por 10.000'][i],true)),
 cfg.social==='integral'?[m('pobreza_2025','Pobreza monetaria (% de personas)'),m('nbi_2025','Al menos una NBI (% de hogares)')]:cfg.social==='vivienda'?[m('pobreza_2025','Pobreza monetaria (% de personas)'),m('vivienda_valor','NBI de vivienda (% de hogares)')]:cfg.social==='doble'?[m('pobreza_2025','Pobreza (%)'),m('hacinamiento_2025','Hacinamiento (%)')]:[m(cfg.social+'_2025',cfg.social==='nbi'?'NBI (%)':'Pobreza extrema (%)')],
 [m('delgadez_2025','Delgadez referencial (%)')],
 [m('inundacion_'+cfg.env+'_2023','Inundación (%)'),m('movimientos_'+cfg.env+'_2023','Movimientos en masa (%)')]]
}
function eligible(r,cfg,side){
 let missing=[]
 if(side==='previsto'&&!r.con_modelo_2026_27)missing.push('Fuera del modelo')
 if(side==='observado'&&r.observado_4s==null)missing.push('Menos de 4 semanas con registros')
 metrics(cfg,side).forEach((group,i)=>{if(cfg.w[i]>0)for(let [k,n] of group)if(!Number.isFinite(r[k])&&(i||!missing.length))missing.push(n)})
 return missing
}
function evaluate(data,cfg,side){
 if(cfg.w.length!==7||cfg.w.some(t=>!Number.isFinite(t)||t<0)||!sum(cfg.w))throw Error('Se necesita al menos un peso positivo.')
 let weights=normalize(cfg.w),fields=metrics(cfg,side),other=side==='previsto'?'observado':'previsto'
 let rows=data.map(r=>{let reason=eligible(r,cfg,side);if(!reason.length&&cfg.group==='comun'&&eligible(r,cfg,other).length)reason.push('Sin par comparable');return {r,reason}})
 let valid=rows.filter(x=>!x.reason.length),n=valid.length
 if(n<2)throw Error('No hay dos territorios comparables.')
 for(const x of valid){
 x.parts=fields.map((g,i)=>g.map(([k,label,rev])=>{
 let val=x.r[k],score=null
 if(weights[i]){let vals=valid.map(t=>t.r[k]);let p=(vals.filter(a=>a<val).length+(vals.filter(a=>a===val).length-1)/2)/(n-1)
 score=100*(rev?1-p:p)}
 return {k,label,val,score,rev}}))
 x.values=x.parts.map((q,i)=>weights[i]?mean(q.map(z=>z.score)):0)
 x.contr=x.values.map((v,i)=>v*weights[i]/100)
 x.score=sum(x.contr);x.hist=Array(n).fill(0)
 }
 // Misma secuencia de pesos para todos los horizontes. Desempates con flujo independiente.
 let seed=cfg.seed>>>0,tie=(cfg.seed^0xabce1234)>>>0
 function draw(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}
 function randomTie(){tie=(Math.imul(tie,1664525)+1013904223)>>>0;return tie/4294967296}
 valid.sort((a,b)=>b.score-a.score||a.r.codigo.localeCompare(b.r.codigo))
 valid.forEach((x,j)=>x.rank=j+1)
 let order=valid.slice()
 for(let t=0;t<cfg.N;t++){
 let z=weights.map(v=>v*(1+cfg.span*(2*draw()-1)))
 let total=sum(z)
 for(let x of valid){let score=0;for(let i=0;i<7;i++)score+=x.values[i]*z[i];x.tmp=score/total;x.tiebreak=randomTie()}
 order.sort((a,b)=>b.tmp-a.tmp||a.tiebreak-b.tiebreak)
 for(let i=0;i<n;i++)order[i].hist[i]++
 }
 for(let x of valid){
 x.top=100*sum(x.hist.slice(0,5))/cfg.N
 let q=v=>{let cum=0;return x.hist.findIndex(h=>(cum+=h)>=cfg.N*v)+1}
 x.lo=q(.05);x.hi=q(.95);x.med=q(.5)
 }
 return {side,weights,valid,rows:[...valid,...rows.filter(x=>x.reason.length)]}
}
function matrix(m,cfg){
 return [['horizonte','codigo','departamento','motivo_sin_puntaje','puesto','puntaje','top5_pct','p05_puesto','mediana_puesto','p95_puesto','casos_4s','tasa_ref_2025','fuente','grupo','ambiente','social','desempeno','simulaciones','variacion','semilla',...dims.map(k=>'peso_pct '+k),...dims.map(k=>'indice '+k),...dims.map(k=>'aporte '+k)],...m.rows.map(x=>[m.side,x.r.codigo,x.r.departamento,x.reason.join(' / '),x.rank,x.score,x.top,x.lo,x.med,x.hi,x.r[m.side+'_4s'],x.r[metrics(cfg,m.side)[0][0][0]],cfg.source,cfg.group,cfg.env,cfg.social,cfg.performance,cfg.N,cfg.span,cfg.seed,...m.weights,...dims.map((k,i)=>m.weights[i]?x.values?.[i]:null),...dims.map((k,i)=>x.contr?.[i])])]
}
function csv(a){return '\uFEFF'+a.map(row=>row.map(v=>'"'+String(v??'').replaceAll('"','""')+'"').join(',')).join('\r\n')}
