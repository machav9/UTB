const fs=require('fs'),assert=require('assert'),path=require('path')
process.chdir(__dirname)
const read=f=>fs.readFileSync(f,'utf8'),write=(n,a)=>fs.writeFileSync(n+'.csv',csv(a))
const engine=read('motor.js')
const {standard,dims,csv,evaluate,matrix,metrics}=Function(engine+';return {standard,dims,csv,evaluate,matrix,metrics}')()
const {data}=JSON.parse(read('datos.json'))
fs.writeFileSync('Panel_UTB.html',read('panel.html').replace('/*DATA*/',()=>read('datos.json')).replace('/*ENGINE*/',()=>engine))
const scenarios={predeterminado:{},comun:{group:'comun'},sin_nutricion:{w:[25,15,20,15,10,0,10]},original:{source:'original'},iguales:{w:dims.map(()=>1)},ambiental_min:{env:'min_pct'},ambiental_max:{env:'max_pct'},anterior:{social:'doble'},vivienda:{social:'vivienda'},NBI:{social:'nbi'},cambios:{performance:'delta'}}
let all=[],hist=[['horizonte','codigo','territorio','puesto','veces','porcentaje']],summary=[['escenario','horizonte','elegibles','puesto','departamento','puntos','top5_pct','p05','p95']]
for(const [scenario,c] of Object.entries(scenarios)){
 let cfg={...standard,...c}
 for(let side of ['observado','previsto']){
  let m=evaluate(data,cfg,side),mx=matrix(m,cfg),n=m.valid.length
  assert.equal(m.rows.length,25)
  assert(Math.abs(m.valid.reduce((a,x)=>a+x.top,0)-500)<1e-7)
  for(let j=0;j<n;j++){
   let x=m.valid[j];assert.equal(x.hist.reduce((a,b)=>a+b,0),5000);assert.equal(m.valid.reduce((s,r)=>s+r.hist[j],0),5000)
   assert(Math.abs(x.contr.reduce((a,b)=>a+b,0)-x.score)<1e-9&&x.score>=0&&x.score<=100)
   if(scenario==='predeterminado')x.hist.forEach((v,i)=>hist.push([side,x.r.codigo,x.r.departamento,i+1,v,v/50]))
   if(j<5)summary.push([scenario,side,n,j+1,x.r.departamento,x.score,x.top,x.lo,x.hi])
  }
  if(scenario==='predeterminado'){write('prioridad_'+side,mx);assert(n===(side==='observado'?16:15));console.log(side,m.valid.slice(0,5).map(x=>[x.r.departamento,x.top,x.contr.map(k=>k.toFixed(1)).join('/')]))}
  if(!all.length)all.push(['escenario',...mx[0]])
  all.push(...mx.slice(1).map(r=>[scenario,...r]))
 }
}
write('matrices_escenarios',all);write('simulaciones_puestos',hist);write('sensibilidad_top5',summary)
fs.writeFileSync('expertos_ejemplo.json',JSON.stringify({dims,experts:[{alias:'Ejemplo · base',w:standard.w},{alias:'Ejemplo · pesos iguales',w:dims.map(()=>1)}]},null,2))
