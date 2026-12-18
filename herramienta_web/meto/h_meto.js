// ===== Versión metodológica: réplica de la app de TB_FINAL =====
const MOPT={group:'independiente',performance:'nivel',social:'integral',env:'pct_solo_clasificados',N:5000,span:0.5,seed:1234567};
const COL=['#02566c','#de793e','#158879','#71659d','#ac8834','#b75879','#8cbf95'],HOG=['nbi','vivienda','NBI1','NBI2','NBI3','NBI4','NBI5'];
const PERIODO={observado:'1–28 nov 2026',previsto:'20 dic 2026 – 16 ene 2027'},MESES=['ene','feb','mar','abr','may','jun','jul','ago','sep','oct','nov','dic'];
const CAPAS={Salud:'#007568','Inundación':'#185FC0','Movimiento en masa':'#A8480D'};
let BASE={{BASE}},BP=null;
let DIS={{DIST}},DP=null,ds={dep:"0",ind:"tbr",sel:-1},dv=null;
let mr=null,mode='s',ms={dep:'0',h:'observado'},msource='estricta',PATHS=null,PP=null,vista=null,cl=[];
const tbl=(head,rows)=>`<div class="scroll"><table><thead><tr>${head.split('|').map(t=>`<th scope="col">${t}</th>`).join('')}</tr></thead><tbody>${rows.map(r=>'<tr>'+r.map((v,i)=>i?`<td>${v}</td>`:`<th scope="row">${v}</th>`).join('')+'</tr>').join('')}</tbody></table></div>`;
const hp=(r,k)=>f(r[k+'_valor'])+(r[k+'_precision']==='CV ≤ 15%'?'':'*');
const mlink=(x,h)=>`<button class="link" data-mf="${x.r.codigo}" data-h="${h}">${x.r.departamento}</button>`;
const esc=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'})[c]);
const dname=c=>c==='0'?'Perú':data.find(r=>r.codigo===c).departamento,ncode=c=>parseInt(c,10);
const med=a=>{const v=a.filter(Number.isFinite).sort((x,y)=>x-y);return v.length?(v[(v.length-1)>>1]+v[v.length>>1])/2:null};
const copiar=(t,ok,out)=>{const fail=()=>out('No se pudo copiar en este navegador.');if(!navigator.clipboard)return fail();navigator.clipboard.writeText(t).then(()=>out(ok),fail)};
function mpesos(w){w.forEach((v,i)=>$('mw'+i).value=Math.round(v*100)/100);mlabels()}
function mlabels(){const w=dims.map((_,i)=>$('mw'+i).valueAsNumber),t=w.reduce((a,b)=>a+(b||0),0);w.forEach((x,i)=>$('me'+i).textContent=t?f(100*x/t)+' %':'—')}
function mrows(){return mr.res[ms.h==='observado'?0:1]}
function mrun(){
 const w=dims.map((_,i)=>$('mw'+i).valueAsNumber),c={w,source:msource};
 for(const k of Object.keys(MOPT))c[k]=typeof MOPT[k]==='number'?Number($('m-'+k).value):$('m-'+k).value;
 if(!w.every(x=>Number.isFinite(x)&&x>=0&&x<=100)||!w.some(x=>x>0)||!Number.isInteger(c.seed)||c.seed<1||c.seed>4294967295){$('merr').textContent='Use pesos de 0 a 100 con suma positiva y una semilla entera de 1 a 4 294 967 295.';return}
 $('merr').textContent='Calculando…';
 setTimeout(()=>{try{const both=z=>['observado','previsto'].map(h=>evaluate(data,z,h)),res=both(c),co=c.group==='comun'?res:both({...c,group:'comun'});mr={c,res,co};$('merr').textContent='Cálculo actualizado.';mpinta()}catch(e){$('merr').textContent=e.message}},20)
}
function mpinta(){
 if(!mr)return;
 const cov=s=>data.filter(r=>!eligible(r,{...mr.c,source:s},ms.h).length).length;
 $('msr-o').textContent='Cobertura ampliada · '+cov('original');$('msr-e').textContent='Control estricto · '+cov('estricta');$('mven').textContent=PERIODO[ms.h];
 const c=mr.c;
 $('mstate').innerHTML=`Social: ${({integral:'pobreza monetaria + NBI',vivienda:'pobreza + NBI de vivienda',doble:'pobreza + hacinamiento',nbi:'solo NBI',extrema:'pobreza extrema'})[c.social]} · Base ${c.source} · ${c.group==='comun'?'grupo común':'elegibles por periodo'} · ${f(c.N,0)} simulaciones por periodo · ±${f(100*c.span,0)} % · semilla ${c.seed}<br>Pesos efectivos (%): ${normalize(c.w).map((v,i)=>CORTO[i]+' '+f(v,1)).join(' · ')}`;
 mprior();mresult();mmat();mficha();mmapa();mden();mtb();mval();
}
// --- Prioridad ---
function mprior(){
 const m=mrows(),va=m.valid,all=m.rows,sel=ms.dep!=='0'?all.find(z=>z.r.codigo===ms.dep):null,n=va.length;
 const cas=(sel?[sel]:all).map(z=>z.r[m.side+'_4s']).filter(v=>v!=null),metric=(l,v,d)=>`<div class="metric"><small>${l}</small><strong>${v}</strong><span>${d}</span></div>`;
 $('mkpi').innerHTML=metric('Departamentos evaluables',n+' de '+data.length,'Con matriz completa')
  +(sel?metric(sel.r.departamento,sel.rank?'Puesto '+sel.rank:'Sin puesto',sel.rank?f(sel.score)+' puntos':'Datos insuficientes'):metric('Primera prioridad',va[0].r.departamento,f(va[0].score)+' puntos'))
  +metric('Casos de dengue · 4 semanas',cas.length?f(cas.reduce((a,b)=>a+b,0),0):'Sin dato',sel?PERIODO[ms.h]:'Suma parcial de '+cas.length+' territorios')
  +metric('Entre los cinco primeros',sel?(sel.rank?f(sel.top)+' %':'Sin dato'):va.filter(z=>z.top>=80).length+' estables',sel?'En '+f(c0().N,0)+' simulaciones':'En ≥ 80 % de las simulaciones');
 $('mrank').innerHTML=all.map(z=>{const ok=z.rank!=null;return `<button class="fila${z.r.codigo===ms.dep?' elegida':''}" data-d="${z.r.codigo}"><span>${ok?z.rank:'–'}</span><strong>${z.r.departamento}</strong><span class="meter">${ok?`<i style="width:${z.score}%;background:${z.rank<=5?'#8c1d2c':'#c68615'}"></i>`:''}</span><span>${ok?f(z.score):'S/D'}</span></button>`}).join('');
 let lec;
 if(!sel)lec=`En ${PERIODO[ms.h]} las tres primeras prioridades son ${va.slice(0,3).map(z=>z.r.departamento).join(', ')}. ${all.length-n} territorios quedan sin puesto. La falta de datos no implica riesgo bajo.`;
 else if(!sel.rank)lec=`${sel.r.departamento} no tiene posición calculable. Revise la disponibilidad de ${sel.reason.join(', ')}.`;
 else{const ap=dims.map((d,i)=>[d,sel.contr[i]]).sort((a,b)=>b[1]-a[1]);lec=`${sel.r.departamento} ocupa el puesto ${sel.rank} de ${n} territorios. Los mayores aportes corresponden a ${low(ap[0][0])} y ${low(ap[1][0])}. En el 90 % central de las simulaciones su puesto va de ${sel.lo} a ${sel.hi}.`}
 const r=sel?sel.r:null;
 $('mlect').innerHTML=`<h3>${sel?sel.r.departamento:'Perú'}</h3><p class="note">${esc(lec)}</p>`+(r?tbl('Indicador|Porcentaje',[['Pobreza monetaria',f(r.pobreza_2025)],['Hogares con NBI',f(r.nbi_valor)],['Carencias de vivienda',f(r.vivienda_valor)],['Delgadez referencial',f(r.delgadez_2025)]]):'<p>Seleccione una fila para conocer sus determinantes. S/D indica que faltan datos.</p>')+'<p class="mute">Los grupos evaluables cambian entre horizontes. Evite comparar directamente los puestos.</p>';
}
const c0=()=>mr.c;
// --- Resultados por periodo (mapas pequeños) ---
const P5=['#ffeac1','#f6c977','#eca129','#bd493b','#751229'];
function mresult(){
 const key=$('m-color').value,th=key==='score'?[30,45,55,65]:[10,30,60,90];
 $('mleg').innerHTML=[...th.map((t,i)=>`<li><i style="background:${P5[i]}"></i>${i?th[i-1]+' a menos de '+t:'menos de '+t}</li>`),`<li><i style="background:${P5[4]}"></i>${th[3]} o más</li>`,'<li><i class="none"></i>sin puntaje</li>'].join('');
 const col=v=>v==null?'url(#nd)':P5[th.filter(t=>v>=t).length];
 mr.res.forEach((m,h)=>{
  const mp=m.rows.map(x=>`<path d="${D.geo[x.r.codigo]}" fill="${col(x.rank?x[key]:null)}" stroke="#55202a" stroke-width=".5" data-d="${x.r.codigo}" tabindex="0" role="button" aria-label="${x.r.departamento}: ${x.rank?f(x[key])+(key==='score'?' puntos':' %'):'sin puntaje'}"><title>${x.r.departamento}</title></path>`).join('');
  $(h?'mfut':'mobs').innerHTML=`<p><strong>${m.valid.length} de ${data.length} con puntaje</strong></p><svg class="mapsm" viewBox="0 0 280 380" role="group" aria-label="Prioridad territorial"><defs><pattern id="nd" width="5" height="5" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><rect width="5" height="5" fill="#d4d3da"/><rect width="1.2" height="5" fill="#77757f"/></pattern></defs>${mp}</svg>`
   +tbl('#|Departamento|Puntos|Top 5',m.valid.slice(0,5).map(x=>[x.rank,mlink(x,h),f(x.score),f(x.top,1)+' %']));
 });
 const sm=mr.res[1].rows.find(x=>x.r.codigo==='22');
 $('mwarn').innerHTML=(mr.c.w[5]?'Delgadez referencial en los 25 territorios. Contraste el ranking sin nutrición. ':'Nutrición excluida del cálculo. ')+(mr.c.source==='original'?'Se incluyen valores de TB y población en revisión. ':'')+'<b>San Martín</b> tiene '+f(sm.r.previsto_4s,0)+' casos previstos en cuatro semanas. '+(sm.rank?'Puesto prospectivo '+sm.rank+' en esta configuración.':'Sin puntaje prospectivo por '+sm.reason.join(', ')+'.')+' Tumbes tiene la población de referencia en revisión. El gris no implica baja prioridad.';
}
// --- Matriz, ficha, NBI ---
function mmat(){
 if(!mr)return;const h=+$('m-view').value,c=mr.c;
 if(h===2){const a=mr.co[0].rows,b=mr.co[1].rows;
  $('mmat').innerHTML=`<p>Puestos recalculados sobre los mismos ${mr.co[0].valid.length} departamentos. Un cambio positivo indica ascenso.</p>`+tbl('Departamento|Puesto obs.|Puntos obs.|Puesto futuro|Puntos futuros|Ascenso|Estado',a.map(x=>{const y=b.find(t=>t.r.codigo===x.r.codigo);return [mlink(x,1),x.rank??'—',x.rank?f(x.score):'—',y.rank??'—',y.rank?f(y.score):'—',x.rank&&y.rank?x.rank-y.rank:'—',x.rank&&y.rank?'Comparable':'Sin par']}));return}
 const m=mr.res[h];
 $('mmat').innerHTML=tbl('Departamento|Puesto|Puntos|Top 5 (%)|P5–P95|Casos 4 sem.|Tasa por 100 mil|Sin puntaje por',m.rows.map(x=>[mlink(x,h),x.rank??'—',x.rank?f(x.score):'—',x.rank?f(x.top):'—',x.rank?x.lo+'–'+x.hi:'—',f(x.r[m.side+'_4s'],0),f(x.r[metrics(c,m.side)[0][0][0]]),x.reason.join(' · ')]));
}
function mficha(){
 if(!mr)return;const h=+$('m-hor').value,m=mr.res[h],c=mr.c,x=m.rows.find(z=>z.r.codigo===$('m-sel').value),g=metrics(c,m.side);
 let t=x.rank?`<p class="big">Puesto ${x.rank} de ${m.valid.length} · ${f(x.score)} / 100</p><p>Entra entre los cinco primeros en ${f(x.top)} % de las simulaciones. Puesto mediano ${x.med}; intervalo P5–P95 de ${x.lo} a ${x.hi}.</p><div class="stk" role="img" aria-label="Aporte de cada criterio al puntaje">${x.contr.map((v,i)=>`<span style="width:${v}%;background:${COL[i]}" title="${dims[i]}: ${f(v)}"></span>`).join('')}</div>`:`<p class="note"><strong>Sin puntaje.</strong> ${x.reason.join(' · ')}</p>`;
 if(x.rank){t+=tbl('Criterio|Peso (%)|Índice|Puntos',dims.map((d,i)=>[`<i class="dot" style="background:${COL[i]}"></i>${d}`,f(m.weights[i]),m.weights[i]?f(x.values[i]):'Inactivo',f(x.contr[i])]));
  t+=`<details><summary>Distribución de puestos simulados</summary>${tbl('Puesto|Porcentaje de simulaciones',x.hist.map((v,j)=>[j+1,`<span class="meter" style="display:inline-block;width:6rem;vertical-align:middle"><i style="width:${100*v/c.N}%"></i></span> ${f(100*v/c.N)} %`]))}</details>`}
 t+='<h4>Valores y percentiles orientados a prioridad</h4>'+tbl('Indicador|Valor|Mayor prioridad si…|Percentil',g.flatMap((q,i)=>q.map(([k,l,rev],j)=>[l,f(x.r[k]),rev?'Menor':'Mayor',x.rank?f(x.parts?.[i]?.[j]?.score):'sin dato'])));
 $('mficha').innerHTML=t;
}
// --- Gráficos de líneas en SVG ---
function lc(o){
 const W=640,H=300,L=58,R=14,T=12,B=34,pts=o.series.flatMap(s=>s.pts.filter(p=>p[1]!=null)),bd=o.band||[];
 if(!pts.length)return '<p class="note">No hay registros para este territorio.</p>';
 const xs=pts.map(p=>p[0]).concat(bd.map(b=>b[0])),xmin=o.xmin??Math.min(...xs),xmax=o.xmax??Math.max(...xs),ymax=o.ymax??Math.max(1,...pts.map(p=>p[1]),...bd.map(b=>b[2]))*1.08,ymin=o.ymin??0;
 const X=x=>L+(x-xmin)/((xmax-xmin)||1)*(W-L-R),Y=y=>T+(1-(y-ymin)/((ymax-ymin)||1))*(H-T-B);
 let g=[0,.25,.5,.75,1].map(p=>{const v=ymin+(ymax-ymin)*p;return `<path d="M${L} ${Y(v).toFixed(1)}H${W-R}" stroke="#e4e1e6"/><text x="${L-6}" y="${(Y(v)+4).toFixed(1)}" text-anchor="end" font-size="12" fill="#55525e">${o.yfmt?o.yfmt(v):f(v,0)}</text>`}).join('');
 g+=(o.xt||[]).map(([x,l])=>`<text x="${X(x).toFixed(1)}" y="${H-10}" text-anchor="middle" font-size="12" fill="#55525e">${l}</text>`).join('');
 if(bd.length)g+=`<path d="M${bd.map(b=>X(b[0]).toFixed(1)+' '+Y(b[2]).toFixed(1)).join('L')}L${[...bd].reverse().map(b=>X(b[0]).toFixed(1)+' '+Y(b[1]).toFixed(1)).join('L')}Z" fill="${o.bandColor||'#176a81'}" opacity=".15"/>`;
 for(const s of o.series){let d='',up=false;for(const [x,y] of s.pts){if(y==null){up=false;continue}d+=(up?'L':'M')+X(x).toFixed(1)+' '+Y(y).toFixed(1);up=true}
  g+=`<path d="${d}" fill="none" stroke="${s.color}" stroke-width="2.2"${s.dash?' stroke-dasharray="6 4"':''}/>`;
  if(o.dots)g+=s.pts.filter(p=>p[1]!=null).map(p=>`<circle cx="${X(p[0]).toFixed(1)}" cy="${Y(p[1]).toFixed(1)}" r="3.6" fill="${s.color}"/>`).join('')}
 return `<svg class="chart" viewBox="0 0 ${W} ${H}" role="img" aria-label="${esc(o.aria)}">${g}</svg>`+(o.series.length>1?'<ul class="legend">'+o.series.map(s=>`<li><i style="background:${s.color}"></i>${s.name}</li>`).join('')+'</ul>':'')+(o.table?`<details><summary>Ver los valores en tabla</summary>${o.table}</details>`:'');
}
const dayn=s=>Date.parse(s)/864e5,qticks=(a,b)=>{const t=[];const d=new Date(a*864e5);d.setUTCDate(1);for(;;){const x=Date.UTC(d.getUTCFullYear(),d.getUTCMonth(),1)/864e5;if(x>b)break;if(x>=a&&d.getUTCMonth()%3===0)t.push([x,MESES[d.getUTCMonth()]+' '+String(d.getUTCFullYear()).slice(2)]);d.setUTCMonth(d.getUTCMonth()+1)}return t};
const sinX=(msg)=>`<p class="note">${msg}</p>`;
// --- Dengue semanal ---
function mden(){
 const nd=$('mdchart');if(!X){nd.innerHTML=sinX('Cargando datos…');return}
 const dep=ms.dep,code=ncode(dep),row=dep==='0'?null:data.find(r=>r.codigo===dep),side=ms.h;
 const agg=(rows,k)=>{const m=new Map();for(const r of rows){if(dep!=='0'&&r.codigo!==code)continue;if(r[k]==null)continue;m.set(r.inicio,(m.get(r.inicio)||0)+r[k])}return [...m].sort((a,b)=>a[0]<b[0]?-1:1)};
 const ob=agg(X.s,'casos'),pr=agg(X.p,'previstos');
 let txt;
 if(!row){const nn=data.filter(r=>r[side+'_4s']!=null).length;txt=`Perú tiene datos de cuatro semanas para ${nn} territorios en esta ventana. Las líneas suman solo los datos disponibles cada semana. La cobertura cambia y puede explicar parte de las diferencias.`}
 else{const o=row.observado_4s,fo=row.previsto_4s;txt=`${row.departamento} · Observado en noviembre de 2026 (4 semanas): ${f(o,0)}. Pronóstico del 20 dic al 16 ene: ${f(fo,0)}. ${fo==null?'No hay modelo para este territorio.':o==null?'No hay ventana observada completa.':'Diferencia prevista de '+f(fo-o,0)+' casos respecto de noviembre.'}`}
 $('mdtext').textContent=txt;
 const bd=dep==='0'?[]:X.p.filter(r=>r.codigo===code&&r.inferior!=null).map(r=>[dayn(r.inicio),r.inferior,r.superior]);
 const all=[...ob,...pr].map(a=>dayn(a[0]));
 nd.innerHTML=all.length?lc({series:[{name:'Observado',color:'#8c1d2c',pts:ob.map(a=>[dayn(a[0]),a[1]])},{name:'Pronóstico',color:'#176a81',pts:pr.map(a=>[dayn(a[0]),a[1]])}],band:bd,xt:qticks(Math.min(...all),Math.max(...all)),aria:'Casos de dengue por semana, observados y pronosticados, '+dname(dep)}):sinX('No hay semanas con registros para este territorio.');
}
// --- Tuberculosis ---
function mtb(){
 if(!X){['mtchart','mdachart','mmchart','mextra'].forEach(i=>$(i).innerHTML=sinX('Cargando datos…'));return}
 const dep=ms.dep,code=ncode(dep),ind=$('m-ind').value,yrs=[2018,2019,2020,2021,2022,2023,2024,2025],lugar=dname(dep);
 const val=y=>{const z=X.tb.filter(r=>r.anio===y&&(dep==='0'||r.codigo===code)).map(r=>r[ind]);return dep==='0'?med(z):(z[0]??null)},nn=y=>X.tb.filter(r=>r.anio===y&&r[ind]!=null).length;
 const a=val(2024),b=val(2025),unit=ind==='captacion'?'por 100 atenciones':'puntos porcentuales';
 $('mttext').textContent=`${dep==='0'?'Mediana departamental sin ponderar':lugar} · 2024 ${f(a,2)} · 2025 ${f(b,2)}. ${a==null||b==null?'La falta de datos impide comparar estos años.':'Cambio de '+f(b-a,2)+' '+unit+'.'}${dep==='0'?' Cobertura de '+nn(2024)+' y '+nn(2025)+' territorios.':''}`;
 const pts=yrs.map(y=>[y,val(y)]);
 $('mtchart').innerHTML=lc({series:[{name:'Indicador',color:'#8c1d2c',pts}],dots:true,xt:yrs.map(y=>[y,y]),ymin:0,yfmt:v=>f(v,ind==='captacion'?1:0),aria:'Indicador anual de TB, '+lugar,table:tbl('Año|Valor',pts.map(p=>[p[0],f(p[1],2)]))});
 const dy=yrs.map(y=>{const z=X.den.filter(r=>r.anio===y&&(dep==='0'||r.codigo===code)&&r.casos!=null);return [y,z.length?z.reduce((s,r)=>s+r.casos,0):null,z.length]});
 const top=dy.filter(p=>p[1]!=null).sort((p,q)=>q[1]-p[1])[0],ns=dy.map(p=>p[2]).filter(Boolean);
 $('mdatext').textContent=top?`${lugar} · El mayor conteo registrado fue de ${f(top[1],0)} casos en ${top[0]}. ${dep==='0'?'Se suman los registros disponibles de '+Math.min(...ns)+' a '+Math.max(...ns)+' territorios por año. ':''}Compare ambos gráficos por año. La coincidencia temporal no demuestra causalidad.`:`${lugar} · Sin registros anuales de dengue.`;
 $('mdachart').innerHTML=lc({series:[{name:'Casos de dengue',color:'#176a81',pts:dy.map(p=>[p[0],p[1]])}],dots:true,xt:yrs.map(y=>[y,y]),yfmt:v=>f(v,0),aria:'Casos anuales de dengue, '+lugar,table:tbl('Año|Casos',dy.map(p=>[p[0],f(p[1],0)]))});
 // mensual
 const k=$('m-ser').value,nm=dep==='0'?data.map(r=>norm(r.departamento)):[norm(dname(dep))],ser=D.mensual,len=ser[nm[0]].length;
 const v=Array.from({length:len},(_,i)=>{let at=0,s=0,c=0,na=false,ns_=false,nc=false;for(const n of nm){const q=ser[n][i];if(q[0]!=null){at+=q[0];na=true}if(q[1]!=null){s+=q[1];ns_=true}if(q[2]!=null){c+=q[2];nc=true}}
  const yr=2018+Math.floor(i/12);return k==='casos'?(nc?c:null):yr>2025?null:k==='sri'?(ns_?s:null):(ns_&&na&&at?100*s/at:null)});
 const mpts=v.map((y,i)=>[Date.UTC(2018+Math.floor(i/12),i%12,1)/864e5,y]);
 $('mmchart').innerHTML=lc({series:[{name:'Serie mensual',color:'#8c1d2c',pts:mpts}],xt:[...Array(9)].map((_,i)=>[Date.UTC(2018+i,0,1)/864e5,2018+i]),yfmt:v=>f(v,k==='captacion'?1:0),aria:'Serie mensual del SIGTB, '+lugar});
 $('mmnota').innerHTML='<p class="mute">Atenciones en mayores de 15 años y sintomáticos hasta diciembre de 2025; casos hasta junio de 2026, preliminares.</p><p class="note">Un modelo mensual departamental (2018–2019 y 2023–2025) no encontró asociación entre dengue y sintomáticos identificados: al duplicar el dengue, +0,1 % (IC 95 %: −4,6 a +5,0). No descarta efectos en establecimientos o distritos.</p>'+(dep==='22'?'<p class="note">San Martín: los establecimientos que reportan sintomáticos pasaron de 334 (2019) a 62 (2025). Verificar el subregistro antes de interpretar la caída.</p>':'');
 const ex=X.extra.filter(r=>dep==='0'||r.codigo===code).sort((p,q)=>p.departamento.localeCompare(q.departamento,'es'));
 $('mextra').innerHTML=tbl('Departamento|Éxito de tratamiento 2024 (%)|Pérdida en seguimiento 2024 (%)|Fallecidos 2024 (%)|Contactos por caso|Contactos examinados (%)',ex.map(r=>[dname(String(r.codigo).padStart(2,'0')),f(r.pct_exito),f(r.pct_perdida),f(r.pct_fallecido),f(r.contactos_por_caso,2),f(r.pct_contactos_examinados)]))+'<p class="mute">Tratamiento: cohorte 2024, TB sensible. Contactos: acumulado 2018 a junio de 2026, sin desagregar por año. No entran en el puntaje.</p>';
 const nombres={captacion:'Captación',examen:'Examen de sintomáticos',contactos:'Examen de contactos'};
 $('mefec').innerHTML=tbl('Proceso|Cambio|Intervalo del 95 %',D.efecto.map(e=>[nombres[e.resultado],f(e.beta,3),f(e.li,3)+' a '+f(e.ls,3)]));
}
// --- Validación ---
function mval(){
 if(!X){['mvhist','mvcupos','mvcal','mvdec'].forEach(i=>$(i).innerHTML=sinX('Cargando datos…'));return}
 const dep=ms.dep,code=ncode(dep),xr=X.x.filter(r=>dep==='0'||r.codigo===code);
 if(dep!=='0')$('mvhist').innerHTML=xr.length?tbl('Año|Inicial|Recalibrada|Deterioro',xr.map(z=>[z.evaluacion,f(z.probabilidad,3),f(z.ajustada,3),z.evento==null?'Sin verificar':z.evento===1?'Sí':'No'])):`<p>Sin predicciones evaluables para ${dname(dep)}.</p>`;
 else $('mvhist').innerHTML=`<p>${X.x.filter(z=>z.evento!=null).length} de ${X.x.length} predicciones verificadas. Ocurrieron ${X.x.reduce((a,z)=>a+(z.evento||0),0)} deterioros. Seleccione un departamento para ver su historial.</p>`;
 const k=+(document.querySelector('input[name=mk]:checked')||{value:5}).value,u=X.u.filter(z=>z.evaluacion===0&&z.cupos===k);
 $('mvcupos').innerHTML=tbl('Estrategia|Verificados|Aciertos|Falsas alertas|Omitidos|Precisión (%)|Sensibilidad (%)',u.map(z=>[z.metodo,z.verificados,z.aciertos,z.falsas,z.omitidos,f(z.vpp*100),f(z.sensibilidad*100)]))+'<p class="mute">Total de tres años. Se eligieron los puestos antes de excluir resultados sin verificar. La recalibración mantiene el orden del modelo de procesos. La matriz histórica usa dengue anual.</p>';
 const cm=X.m,t0=cm.find(z=>z.evaluacion===0);
 $('mvcal').innerHTML=tbl('Año|Observado|Inicial|Recalibrado|Brier inicial|Brier final',cm.map(z=>[z.evaluacion===0?'Conjunto':z.evaluacion,f(z.observada,3),f(z.original,3),f(z.ajustada,3),f(z.brier_inicial,3),f(z.brier_final,3)]))+`<p class="note">Cada intercepto se ajustó con predicciones verificadas de años anteriores desde 2022. El error de Brier pasó de ${f(t0.brier_inicial,3)} a ${f(t0.brier_final,3)} y la probabilidad recalibrada media fue ${f(t0.ajustada,3)} frente a ${f(t0.observada,3)} observado. Mantener el modelo como experimental.</p>`;
 const dd=X.d,mk=n=>dd.map(z=>[z.umbral*100,z[n]]);
 $('mvdec').innerHTML=lc({series:[{name:'Inicial',color:'#8c1d2c',pts:mk('inicial')},{name:'Recalibrado',color:'#176a81',pts:mk('recalibrado')},{name:'Todos',color:'#be7600',pts:mk('todos')},{name:'Ninguno',color:'#666',pts:mk('ninguno'),dash:true}],ymin:Math.min(0,...dd.map(z=>Math.min(z.inicial,z.recalibrado,z.todos,0))),xt:[...new Set(dd.map(z=>z.umbral*100))].filter((_,i)=>i%2===0).map(x=>[x,x+' %']),yfmt:v=>f(v,2),aria:'Beneficio neto según el umbral de decisión'});
}
// --- Mapa en canvas (sin fondo cartográfico) ---
function ramp(v){if(v==null)return '#bbbcc3';const st=[[0,[255,234,193]],[33,[236,161,41]],[66,[189,73,59]],[100,[117,18,41]]];v=Math.max(0,Math.min(100,v));for(let i=1;i<4;i++)if(v<=st[i][0]){const a=st[i-1],b=st[i],t=(v-a[0])/(b[0]-a[0]);return 'rgb('+[0,1,2].map(k=>Math.round(a[1][k]+(b[1][k]-a[1][k])*t)).join(',')+')'}}
function prepMapa(){
 if(PATHS)return;PATHS={};let X0=1e9,Y0=1e9,X1=-1e9,Y1=-1e9;
 for(const [c,d] of Object.entries(D.geo)){const n=d.match(/-?[\d.]+/g).map(Number);let a=1e9,b=1e9,e=-1e9,g=-1e9;for(let i=0;i<n.length;i+=2){a=Math.min(a,n[i]);e=Math.max(e,n[i]);b=Math.min(b,n[i+1]);g=Math.max(g,n[i+1])}
  PATHS[c]={p:new Path2D(d),bb:[a,b,e,g]};X0=Math.min(X0,a);Y0=Math.min(Y0,b);X1=Math.max(X1,e);Y1=Math.max(Y1,g)}
 PATHS.all=[X0,Y0,X1,Y1];
}
function prepBase(){
 if(BP||!BASE)return;BP={paises:new Path2D(BASE.paises),lagos:new Path2D(BASE.lagos),rios:new Path2D(BASE.rios)};
}
function prepPuntos(){if(PP||!PTS)return;PP={};for(const [t,z] of Object.entries(PTS))PP[t]={x:Float32Array.from(z.x),y:Float32Array.from(z.y),c:Int16Array.from(z.c),n:z.n}}
function valorMapa(){const t=$('mtema').value,v={};if(t==='puntaje')mrows().rows.forEach(z=>v[z.r.codigo]=z.rank?z.score:null);else data.forEach(r=>v[r.codigo]=r[t]);return {v,t}}
function mmapa(){
 if(!mr)return;prepMapa();prepBase();prepPuntos();
 $('mcuenta').innerHTML=Object.entries(CAPAS).map(([t,c])=>{const n=PP&&PP[t]?(ms.dep==='0'?PP[t].c.length:PP[t].c.filter(q=>q===ncode(ms.dep)).length):null;return `<div style="color:${c}"><span class="mapl" style="background:${c}"></span>${t} · ${n==null?'…':f(n,0)}</div>`}).join('');
 const {t}=valorMapa();
 $('mmleg').innerHTML=t==='puntaje'?'<li><i style="background:#751229"></i>65 o más</li><li><i style="background:#bd493b"></i>55–64</li><li><i style="background:#eca129"></i>45–54</li><li><i style="background:#f6c977"></i>30–44</li><li><i style="background:#ffeac1"></i>menos de 30</li><li><i class="none"></i>sin puntaje</li>':'<li><i style="background:linear-gradient(90deg,#ffeac1,#eca129,#bd493b,#751229);width:6rem"></i>0 % a 100 %</li><li><i class="none"></i>sin dato</li>';
 mapaDraw();
}
function mapaDraw(){
 const cv=$('mcv');if(!PATHS||!mr||!cv||!cv.offsetParent)return;
 const W=cv.clientWidth,dpr=Math.min(2,window.devicePixelRatio||1),sel=ms.dep!=='0'?PATHS[ms.dep]:null,bb=sel?sel.bb:PATHS.all,pad=sel?.12:.04,bw=bb[2]-bb[0],bh=bb[3]-bb[1];
 const H=Math.round(Math.min(W*1.15,Math.max(300,W*(bh/bw)))),sc=Math.min(W/(bw*(1+2*pad)),H/(bh*(1+2*pad))),tx=(W-bw*sc)/2-bb[0]*sc,ty=(H-bh*sc)/2-bb[1]*sc;
 cv.width=Math.round(W*dpr);cv.height=Math.round(H*dpr);cv.style.height=H+'px';
 const g=cv.getContext('2d'),{v,t}=valorMapa();vista={sc,tx,ty,dpr,v,t};
 g.setTransform(dpr*sc,0,0,dpr*sc,dpr*tx,dpr*ty);g.strokeStyle='#55202a';
 g.fillStyle='#cfe3ef';g.fillRect(0,0,W,H);
 if(BP){g.setTransform(dpr*sc,0,0,dpr*sc,dpr*tx,dpr*ty);g.fillStyle='#ece8df';g.strokeStyle='#bdb7aa';g.lineWidth=.8/sc;g.fill(BP.paises,'evenodd');g.stroke(BP.paises);g.fillStyle='#cfe3ef';g.fill(BP.lagos,'evenodd');g.strokeStyle='#8fb8d6';g.lineWidth=.9/sc;g.stroke(BP.lagos);g.strokeStyle='#8fb8d6';g.lineWidth=(sel?1.3:.8)/sc;g.stroke(BP.rios);g.strokeStyle='#55202a'}
 for(const c of Object.keys(D.geo)){g.fillStyle=t==='puntaje'?(v[c]==null?'#bbbcc3':color(v[c])):ramp(v[c]);g.globalAlpha=sel&&c!==ms.dep?.5:.82;g.fill(PATHS[c].p,'evenodd');g.globalAlpha=1;g.lineWidth=(c===ms.dep?2.6:.8)/sc;g.stroke(PATHS[c].p)}
 g.setTransform(dpr,0,0,dpr,0,0);cl=[];
 if(BASE){g.font='11px system-ui';g.textBaseline='middle';g.textAlign='left';const min=sel?60000:250000,ocup=[];
  for(const q of BASE.ciudades){if(q.p<min)continue;const x=q.x*sc+tx,y=q.y*sc+ty;if(x<4||y<4||x>W-4||y>H-4)continue;if(sel&&!(x>0&&y>0))continue;const w=g.measureText(q.n).width;if(ocup.some(o=>Math.abs(o[0]-x)<Math.max(w,o[2])+6&&Math.abs(o[1]-y)<12))continue;ocup.push([x,y,w]);const per=q.c==='Peru';g.fillStyle=per?'#2b2b33':'#7a7885';g.beginPath();g.arc(x,y,2.4,0,7);g.fill();g.lineWidth=3;g.strokeStyle='rgba(255,255,255,.85)';g.strokeText(q.n,x+5,y);g.fillStyle=per?'#2b2b33':'#7a7885';g.fillText(q.n,x+5,y)}}
 if(!PP)return;
 for(const [tipo,col] of Object.entries(CAPAS)){
  if(!$('cap-'+tipo).checked||!PP[tipo])continue;const q=PP[tipo],cell=sel?26:30,m=new Map();
  for(let i=0;i<q.c.length;i++){if(ms.dep!=='0'&&q.c[i]!==ncode(ms.dep))continue;const x=q.x[i]*sc+tx,y=q.y[i]*sc+ty;if(x<0||y<0||x>W||y>H)continue;const k=Math.floor(x/cell)+','+Math.floor(y/cell),e=m.get(k);if(e){e.sx+=x;e.sy+=y;e.i.push(i)}else m.set(k,{sx:x,sy:y,i:[i]})}
  g.font='bold 11px system-ui';g.textAlign='center';g.textBaseline='middle';
  for(const e of m.values()){const n=e.i.length,x=e.sx/n,y=e.sy/n,r=n===1?4.5:Math.min(18,9+Math.log2(n)*1.6);g.beginPath();g.arc(x,y,r,0,7);g.fillStyle=col;g.globalAlpha=.92;g.fill();g.globalAlpha=1;g.lineWidth=1.2;g.strokeStyle='#fff';g.stroke();if(n>1){g.fillStyle='#fff';g.fillText(n>999?Math.round(n/100)/10+'k':n,x,y)}cl.push({x,y,r:r+3,i:e.i,tipo})}
 }
}
function mapaHit(e){
 const cv=$('mcv'),b=cv.getBoundingClientRect(),px=e.clientX-b.left,py=e.clientY-b.top;
 for(let k=cl.length-1;k>=0;k--){const c=cl[k];if(Math.hypot(px-c.x,py-c.y)<=c.r)return {cluster:c,px,py}}
 if(!vista)return null;const g=cv.getContext('2d');g.setTransform(vista.dpr*vista.sc,0,0,vista.dpr*vista.sc,vista.dpr*vista.tx,vista.dpr*vista.ty);
 let hit=null;for(const c of Object.keys(D.geo))if(g.isPointInPath(PATHS[c].p,px*vista.dpr,py*vista.dpr,'evenodd')){hit=c;break}
 g.setTransform(vista.dpr,0,0,vista.dpr,0,0);return {dep:hit,px,py};
}
function iniciarMapa(){
 const cv=$('mcv');
 cv.onmousemove=e=>{const h=mapaHit(e),tip=$('mtip');if(!h||(!h.dep&&!h.cluster)){tip.hidden=true;return}
  tip.textContent=h.cluster?(h.cluster.i.length>1?h.cluster.i.length+' ubicaciones · '+h.cluster.tipo:PP[h.cluster.tipo].n[h.cluster.i[0]]):dname(h.dep)+' · '+(vista.v[h.dep]==null?'sin dato':f(vista.v[h.dep])+(vista.t==='puntaje'?' puntos':' %'));
  tip.hidden=false;tip.style.left=Math.min(h.px+12,cv.clientWidth-160)+'px';tip.style.top=(h.py+12)+'px'};
 cv.onmouseleave=()=>$('mtip').hidden=true;
 cv.onclick=e=>{const h=mapaHit(e);if(!h)return;const pop=$('mpop');
  if(h.cluster){const c=h.cluster,names=c.i.slice(0,6).map(i=>PP[c.tipo].n[i]);pop.textContent=c.tipo+': '+names.join(' · ')+(c.i.length>6?' · y '+(c.i.length-6)+' más. Seleccione un departamento para acercar el mapa.':'');pop.hidden=false;return}
  pop.hidden=true;if(h.dep)elegirDep(h.dep)};
 $('mtema').onchange=mmapa;Object.keys(CAPAS).forEach(t=>$('cap-'+t).onchange=mmapa);$('mpais').onclick=()=>elegirDep('0');
 let rz;addEventListener('resize',()=>{clearTimeout(rz);rz=setTimeout(mapaDraw,150)});
}
function xlista(){respIniciar();if(ZX){idxIniciar();respRender()}if(DIS)disIniciar();if(BASE)prepBase();if(PTS)prepPuntos();if(mr)mpinta()}
function elegirDep(c){ms.dep=c;$('mdep').value=c;if(c!=='0'){$('m-sel').value=c}if(mr)mpinta()}
// --- Arranque de la versión metodológica ---
function iniciarMeto(){
 $('mw').innerHTML=dims.map((d,i)=>`<label for="mw${i}">${d}</label><input type="number" id="mw${i}" min="0" max="100" step="0.5" value="${standard.w[i]}" inputmode="decimal"><span id="me${i}" class="mute"></span>`).join('');
 $('mw').oninput=mlabels;mlabels();
 const ord=[...data].sort((a,b)=>a.departamento.localeCompare(b.departamento,'es'));
 $('mdep').innerHTML='<option value="0">Perú</option>'+ord.map(d=>`<option value="${d.codigo}">${d.departamento}</option>`).join('');
 $('m-sel').innerHTML=ord.map(d=>`<option value="${d.codigo}">${d.departamento}</option>`).join('');$('m-sel').value='16';
 const hl=['≥ 1 NBI','Vivienda','Inadecuada','Hacinamiento','Sin SS. HH.','Inasistencia escolar','Dependencia alta'];
 $('mnbi').innerHTML=tbl('Departamento|'+hl.join('|'),[...data].sort((a,b)=>b.nbi_valor-a.nbi_valor).map(r=>[r.departamento,...HOG.map(k=>hp(r,k))]));
 $('mp0').onclick=()=>{mpesos(standard.w);mrun()};$('mp1').onclick=()=>{mpesos(Array(7).fill(1));mrun()};
 $('mp2').onclick=()=>{mpesos(standard.w.map((v,i)=>i===5?0:v));mrun()};$('mp3').onclick=()=>{mpesos(st.w);mrun()};
 $('mcalc').onclick=mrun;$('mahp').onclick=abrirAhp;$('mgoexp').onclick=()=>show('m-conf');
 $('mreset').onclick=()=>{for(const k of Object.keys(MOPT))$('m-'+k).value=MOPT[k];mpesos(standard.w);mrun()};
 $('mrst').onclick=()=>{ms={dep:'0',h:'observado'};msource='estricta';document.querySelector('input[name=mh][value=observado]').checked=true;document.querySelector('input[name=msr][value=estricta]').checked=true;$('mdep').value='0';$('mtema').value='puntaje';Object.keys(CAPAS).forEach(t=>$('cap-'+t).checked=false);$('m-ind').value='captacion';$('m-ser').value='sri';show('m-prior');mrun()};
 $('mdep').onchange=e=>elegirDep(e.target.value);
 document.querySelectorAll('input[name=mh]').forEach(r=>r.onchange=()=>{ms.h=r.value;mpinta()});
 document.querySelectorAll('input[name=msr]').forEach(r=>r.onchange=()=>{msource=r.value;mrun()});
 document.querySelectorAll('input[name=mk]').forEach(r=>r.onchange=mval);
 $('m-view').onchange=mmat;$('m-sel').onchange=$('m-hor').onchange=mficha;$('m-color').onchange=()=>mr&&mresult();$('m-ind').onchange=$('m-ser').onchange=mtb;
 $('mcopy').onclick=()=>{if(!mr)return;const m=mr.res[+$('m-view').value===1?1:0];copiar('Departamento\tPuesto\tPuntos\tTop5 %\tP5\tP95\n'+m.rows.map(x=>[x.r.departamento,x.rank??'',x.rank?f(x.score):'',x.rank?f(x.top):'',x.rank?x.lo:'',x.rank?x.hi:''].join('\t')).join('\n'),'Matriz copiada.',t=>$('merr').textContent=t)};
 $('mcopyp').onclick=()=>{if(!mr)return;const m=mrows();copiar('Departamento\tPuesto\tPuntos\tTop5 %\n'+m.rows.map(x=>[x.r.departamento,x.rank??'',x.rank?f(x.score):'',x.rank?f(x.top):''].join('\t')).join('\n'),'Prioridad copiada.',t=>$('mcopyp').textContent=t.startsWith('No')?'No se pudo copiar':'Copiado')};
 document.addEventListener('click',e=>{
  const d=e.target.closest('[data-d]');if(d){elegirDep(d.dataset.d);return}
  const b=e.target.closest('[data-mf]');if(!b)return;$('m-sel').value=b.dataset.mf;$('m-hor').value=b.dataset.h==='2'?'1':b.dataset.h;mficha();show('m-conf');$('h-mf').focus({preventScroll:true});$('h-mf').scrollIntoView({block:'start'})});
 iniciarMapa();
}
function setMode(m){
 mode=m;document.body.dataset.mode=m;$('ms').setAttribute('aria-pressed',m==='s');$('mm').setAttribute('aria-pressed',m==='m');
 if(m==='m'&&!mr)mrun();
 show(m==='s'?'v-resp':'m-prior');
 $('status').textContent=m==='m'?'':'Versión simplificada.';
 if(m==='s')render();else if(mr)mpinta();
}
function alMostrar(id){
 if(id==='m-chat')$('chatslot').appendChild($('chatbox'));
 if(id==='m-dis')setTimeout(disMapa,0);
 if(id==='v-resp')respRender();if(id==='m-its')itsRender();if(id==='m-pri')priRender();
 if(id==='m-map')setTimeout(()=>{mmapa()},0);
}
// ===== Asistente (Claude, sin clave) =====
const CHAT_INSTR='Eres analista de vigilancia departamental en Perú. Responde en español claro solo sobre TB, dengue y continuidad operativa con los datos agregados enviados. No inventes cifras ni extrapoles territorios faltantes. Distingue observación, pronóstico y simulación. Cita periodo, universo y límites. Sin inferencia causal, diagnósticos ni datos personales. El puntaje es prioridad relativa, no probabilidad. Si falta información, dilo. Usa Markdown breve, títulos en negrita, tablas con encabezado y separadores, sin HTML, enlaces ni bloques de código. Traduce nombres internos y usa coma decimal.';
let hist=[],busy=false,ultimo=0;
function md(t){
 const e=s=>s.replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;'),inl=s=>s.replace(/\*\*([^*]+)\*\*/g,'<strong>$1</strong>');
 let out='',tab=[],ul=[];
 const cierra=()=>{if(tab.length){const rows=tab.filter(r=>!/^[\s|:-]+$/.test(r)).map(r=>r.replace(/^\||\|$/g,'').split('|').map(c=>inl(c.trim())));
   if(rows.length)out+='<div class="scroll"><table><thead><tr>'+rows[0].map(c=>`<th scope="col">${c}</th>`).join('')+'</tr></thead><tbody>'+rows.slice(1).map(r=>'<tr>'+r.map(c=>`<td>${c}</td>`).join('')+'</tr>').join('')+'</tbody></table></div>';tab=[]}
  if(ul.length){out+='<ul>'+ul.map(x=>`<li>${inl(x)}</li>`).join('')+'</ul>';ul=[]}};
 for(const raw of e(t).split('\n')){const l=raw.trim();
  if(l.startsWith('|')){if(ul.length)cierra();tab.push(l);continue}
  if(/^[-*] /.test(l)){if(tab.length)cierra();ul.push(l.slice(2));continue}
  cierra();if(l)out+='<p>'+inl(l.replace(/^#+\s*/,''))+'</p>'}
 cierra();return out;
}
function contexto(){
 const ex=st.ex.length?{n:st.ex.length,promedio_pct:Object.fromEntries(dims.map((d,i)=>[d,+media(st.ex)[i].toFixed(1)]))}:'sin ponderaciones de expertos';
 const lim='TB 2025 preliminar. Nutrición referencial. Tasas con proyecciones de población (TB 2025; dengue y personal 2026); Tumbes por validar. El porcentaje entre cinco primeros es estabilidad en 5 000 simulaciones. Sin dato no significa riesgo bajo.',
  val='AUC 0,70 (índice de procesos) y 0,66 (matriz); 77 predicciones verificadas; probabilidades mal calibradas; no usar como umbral';
 if(mode==='m'&&mr){
  const m=mrows(),dep=ms.dep,sel=dep==='0'?null:m.rows.find(z=>z.r.codigo===dep),r=sel?sel.r:null,code=ncode(dep);
  return JSON.stringify({vista:'metodológica',territorio:dname(dep),periodo:PERIODO[ms.h],tipo:ms.h,configuracion:{cobertura:mr.c.source,grupo:mr.c.group,simulaciones:mr.c.N,variacion:mr.c.span,pesos_pct:Object.fromEntries(dims.map((d,i)=>[d,+normalize(mr.c.w)[i].toFixed(1)]))},
   departamentos_con_puntaje:m.valid.length,de:data.length,prioridad_top10:m.valid.slice(0,10).map(z=>({puesto:z.rank,departamento:z.r.departamento,puntaje:+z.score.toFixed(1),entre_cinco_primeros_pct:+z.top.toFixed(1),p05_p95:[z.lo,z.hi]})),
   seleccionado:sel?(sel.rank?{puesto:sel.rank,puntaje:+sel.score.toFixed(1),aporte:Object.fromEntries(dims.map((d,i)=>[d,+sel.contr[i].toFixed(1)])),entre_cinco_primeros_pct:+sel.top.toFixed(1),p05_p95:[sel.lo,sel.hi]}:{sin_puntaje:sel.reason}):'Perú (sin departamento)',
   casos_dengue_4_semanas:r?r[m.side+'_4s']:null,social:r?{pobreza:r.pobreza_2025,nbi:r.nbi_valor,vivienda:r.vivienda_valor,delgadez:r.delgadez_2025}:null,
   tb_anual:X?X.tb.filter(z=>dep==='0'?false:z.codigo===code):'cargando',extra_tratamiento:X&&dep!=='0'?X.extra.filter(z=>z.codigo===code):null,
   cambio_por_duplicar_dengue:{anual_departamento_anio:D.efecto,mensual_sintomaticos_identificados:{cambio_pct:0.1,ic95:[-4.6,5.0]}},
   validacion_nacional:X?{calibracion:X.m.filter(z=>z.evaluacion===0),cupos5:X.u.filter(z=>z.evaluacion===0&&z.cupos===5)}:val,expertos_ahp:ex,limites:lim});
 }
 const r=data.find(z=>z.codigo===st.sel),m=model,x=m&&m.valid.find(z=>z.r.codigo===st.sel),w=normalize(st.w);
 return JSON.stringify({vista:'simplificada',departamento_seleccionado:r.departamento,periodo:st.side==='observado'?'dengue observado, 1–28 nov 2026':'pronóstico de dengue, 20 dic 2026 – 16 ene 2027',pesos_pct:Object.fromEntries(dims.map((d,i)=>[d,+w[i].toFixed(1)])),
  departamentos_con_puntaje:m?m.valid.length:0,de:data.length,prioridad_top10:m?m.valid.slice(0,10).map(z=>({puesto:z.rank,departamento:z.r.departamento,puntaje:+z.score.toFixed(1),entre_cinco_primeros_pct:+z.top.toFixed(1),p05_p95:[z.lo,z.hi]})):[],
  seleccionado:x?{puesto:x.rank,puntaje:+x.score.toFixed(1),aporte:Object.fromEntries(dims.map((d,i)=>[d,+x.contr[i].toFixed(1)])),entre_cinco_primeros_pct:+x.top.toFixed(1),p05_p95:[x.lo,x.hi]}:{sin_puntaje:(m?m.rows.find(z=>z.r.codigo===st.sel).reason:[])},
  tb_2025:{captacion_por_100_atenciones:r.captacion_2025,sintomaticos_examinados_pct:r.examen_2025,contactos_examinados_pct:r.contactos_2025},
  cambio_por_duplicar_dengue:{anual_departamento_anio:D.efecto,mensual_sintomaticos_identificados:{cambio_pct:0.1,ic95:[-4.6,5.0]}},expertos_ahp:ex,validacion_2022_2025:val,limites:lim});
}
function pintaChat(){$('msgs').innerHTML=hist.map(a=>`<div class="msg"><div class="q">${esc(a.q)}</div><div class="ans">${md(a.a)}</div></div>`).join('')}
async function preguntar(){
 const q=$('cq').value.trim(),st_=t=>$('cst').textContent=t;
 if(busy)return;if(!q||q.length>1200)return st_('Escriba una pregunta de hasta 1 200 caracteres.');
 if(Date.now()-ultimo<6000)return st_('Espere unos segundos antes de enviar otra pregunta.');
 let sample=null;try{sample=await window.claude?.use?.('sample')}catch(e){}
 if(!sample)return st_('El asistente solo funciona cuando el artefacto se abre en Claude con la sesión iniciada.');
 busy=true;ultimo=Date.now();$('send').disabled=true;st_('Elaborando la respuesta…');
 try{
  const prev=hist.slice(-2).map(a=>'Pregunta previa: '+a.q+'\nRespuesta previa: '+a.a.slice(0,600)).join('\n');
  const r=await sample(CHAT_INSTR+'\n\nDatos de la herramienta (JSON):\n'+contexto()+(prev?'\n\nConversación reciente:\n'+prev:'')+'\n\nPregunta: '+q,{cache:false,modelTier:'default'});
  hist=hist.concat([{q,a:r.text||''}]).slice(-6);pintaChat();$('cq').value='';st_('Respuesta generada con IA. Verifique las cifras.');
 }catch(e){st_(e&&e.code==='rate_limited'?'Se alcanzó el límite de uso. Intente más tarde.':e&&e.code==='not_granted'?'No se concedió el permiso para usar el asistente.':'No se obtuvo respuesta. Intente de nuevo.')}
 finally{busy=false;$('send').disabled=false}
}
function iniciarChat(){
 $('chb').onclick=()=>{if(mode==='m'){show('m-chat');$('m-chat').scrollIntoView({block:'start'})}else{$('chatdlg').appendChild($('chatbox'));pintaChat();$('chat').showModal();$('chat').scrollTop=0}};
 $('chx').onclick=()=>$('chat').close();
 $('send').onclick=preguntar;$('clr').onclick=()=>{hist=[];pintaChat();$('cq').value='';$('cst').textContent='Nueva conversación.'};
 document.querySelectorAll('.sug button').forEach(b=>b.onclick=()=>{$('cq').value=b.dataset.s;$('cq').focus()});
}

function efecto(){
 const u={captacion:['Captación de sintomáticos','por 100 atenciones'],examen:['Sintomáticos examinados','puntos porcentuales'],contactos:['Contactos examinados','puntos porcentuales']};
 const sg=(v,k)=>(v>0?'+':v<0?'−':'')+f(Math.abs(v),k);
 const filas=D.efecto.map(e=>[u[e.resultado][0]+' (anual)',`${sg(e.beta,2)} ${u[e.resultado][1]}`,`${sg(e.li,2)} a ${sg(e.ls,2)}`]).concat([['Sintomáticos identificados (mensual)','+0.1 %','−4.6 a +5.0 %']]);
 $('efecto').innerHTML=`<div class="scroll"><table><thead><tr><th scope="col">Actividad de TB</th><th scope="col">Cambio estimado</th><th scope="col">Intervalo del 95 %</th></tr></thead><tbody>${filas.map(a=>`<tr><th scope="row">${a[0]}</th><td>${a[1]}</td><td>${a[2]}</td></tr>`).join('')}</tbody></table></div>`;
}
// ===== Distritos =====
const DIND={i1:['Índice 1: necesidad en TB','0 a 100, pesos iniciales'],i2:['Índice 2: riesgo de disrupción','0 a 100, pesos iniciales'],l1:['Clúster espacial de TB (LISA)','tasa suavizada 2023–2025'],l2:['Clúster espacial de dengue 2026 (LISA)','tasa suavizada 2026'],tbr:['Tasa de TB 2023–2025','por 100 mil hab. al año'],tbn:['Casos de TB 2023–2025','casos notificados'],dnr:['Tasa de dengue 2026','por 100 mil hab.'],dnn:['Casos de dengue 2026','casos confirmados y probables']};
const DCOL=['#ffeac1','#f6c977','#eca129','#bd493b','#751229'];
function dval(i,k){if(k==='i1'||k==='i2')return ZX&&ZX[k]?ZX[k][i]:null;if(k==='l1'||k==='l2')return ZX?ZX.dis[k][i]:null;const n=k.startsWith('tb')?DIS.tb3[i]:DIS.den26[i];if(n===-1)return -1;
 if(k==='tbn'||k==='dnn')return n;const p=k==='tbr'?DIS.pob[i]:DIS.pob26[i];if(!(p>0))return null;return k==='tbr'?n/3/p*1e5:n/p*1e5}
function dfmt(v,k){if(k[0]==='l')return v==null?'sin dato':LNOM[v];if(k[0]==='i')return v==null?'sin índice':f(v,0);return v==null?'sin dato':v===-1?'<5':f(v,k.endsWith('n')?0:1)}
function dcortes(k){const a=[];for(let i=0;i<DIS.ub.length;i++){const v=dval(i,k);if(v>0)a.push(v)}a.sort((x,y)=>x-y);return [0.2,0.4,0.6,0.8].map(q=>a[Math.floor(q*(a.length-1))])}
function dcolor(v,c,k){if(k&&k[0]==='l')return v==null?'#e3e1da':LCOL[v];if(v==null)return '#e3e1da';if(v===-1)return '#d7cfc2';if(v===0)return '#f7f4ee';let j=0;while(j<4&&v>c[j])j++;return DCOL[j]}
function disIniciar(){
 if(!DIS||DP)return;DP=[];
 DIS.g.forEach(polys=>{const p=new Path2D();let a=1e9,b=1e9,e=-1e9,g=-1e9;for(const r of polys){for(let i=0;i<r.length;i+=2){const x=r[i]/1000,y=-r[i+1]/1000;i===0?p.moveTo(x,y):p.lineTo(x,y);a=Math.min(a,x);e=Math.max(e,x);b=Math.min(b,y);g=Math.max(g,y)}p.closePath()}DP.push({p,bb:[a,b,e,g]})});
 const dn={};DIS.ub.forEach((u,i)=>dn[u.slice(0,2)]=DIS.dep[i]);
 $('d-dep').innerHTML='<option value="0">Perú</option>'+Object.entries(dn).sort((a,b)=>a[1].localeCompare(b[1],'es')).map(([c,n])=>`<option value="${c}">${n}</option>`).join('');
 $('d-dep').onchange=e=>{ds.dep=e.target.value;ds.sel=-1;disMapa()};$('d-ind').onchange=e=>{ds.ind=e.target.value;disMapa()};
 const cv=$('d-cv');
 const hit=e=>{if(!dv)return -1;const b=cv.getBoundingClientRect(),px=e.clientX-b.left,py=e.clientY-b.top,wx=(px-dv.tx)/dv.sc,wy=(py-dv.ty)/dv.sc,g=cv.getContext('2d');g.setTransform(1,0,0,1,0,0);
  for(let i=0;i<DP.length;i++){if(ds.dep!=='0'&&DIS.ub[i].slice(0,2)!==ds.dep)continue;const q=DP[i].bb;if(wx<q[0]||wx>q[2]||wy<q[1]||wy>q[3])continue;if(g.isPointInPath(DP[i].p,wx,wy,'evenodd'))return i}return -1};
 cv.onmousemove=e=>{const i=hit(e),t=$('d-tip');if(i<0){t.hidden=true;return}const b=cv.getBoundingClientRect();t.textContent=DIS.nom[i]+' · '+DIS.dep[i]+' · '+dfmt(dval(i,ds.ind),ds.ind);t.hidden=false;t.style.left=Math.min(e.clientX-b.left+12,cv.clientWidth-200)+'px';t.style.top=(e.clientY-b.top+12)+'px'};
 cv.onmouseleave=()=>$('d-tip').hidden=true;
 cv.onclick=e=>{const i=hit(e);if(i>=0){ds.sel=i;disMapa()}};
 $('d-tab').onclick=e=>{const b=e.target.closest('[data-dd]');if(b){ds.sel=+b.dataset.dd;disMapa();$('d-pan').scrollIntoView({block:'nearest'})}};
 addEventListener('resize',()=>{clearTimeout(disIniciar.t);disIniciar.t=setTimeout(disMapa,150)});
 if(ms.dep!=='0'){const c=String(ms.dep).padStart(2,'0');if(dn[c]){ds.dep=c;$('d-dep').value=c}}
 disMapa();
}
function disMapa(){
 if(!DIS){const t=$('d-res');if(t)t.textContent='Cargando datos distritales…';return}
 if(!DP)disIniciar();const cv=$('d-cv');if(!DP||!cv||!cv.offsetParent)return;
 const k=ds.ind,cor=dcortes(k),idx=[];DIS.ub.forEach((u,i)=>{if(ds.dep==='0'||u.slice(0,2)===ds.dep)idx.push(i)});
 let X0=1e9,Y0=1e9,X1=-1e9,Y1=-1e9;idx.forEach(i=>{const q=DP[i].bb;X0=Math.min(X0,q[0]);Y0=Math.min(Y0,q[1]);X1=Math.max(X1,q[2]);Y1=Math.max(Y1,q[3])});
 const W=cv.clientWidth,dpr=Math.min(2,devicePixelRatio||1),bw=X1-X0,bh=Y1-Y0,pad=.04,H=Math.round(Math.min(W*1.15,Math.max(300,W*(bh/bw)))),sc=Math.min(W/(bw*(1+2*pad)),H/(bh*(1+2*pad))),tx=(W-bw*sc)/2-X0*sc,ty=(H-bh*sc)/2-Y0*sc;
 cv.width=Math.round(W*dpr);cv.height=Math.round(H*dpr);cv.style.height=H+'px';dv={sc,tx,ty};
 const g=cv.getContext('2d');g.setTransform(dpr*sc,0,0,dpr*sc,dpr*tx,dpr*ty);g.fillStyle='#eef2f5';g.fillRect(-1e3,-1e3,2e3,2e3);
 const trazo=ds.dep==='0'?.35:.7;
 for(let i=0;i<DP.length;i++){const en=ds.dep==='0'||DIS.ub[i].slice(0,2)===ds.dep;g.globalAlpha=en?1:.25;g.fillStyle=dcolor(dval(i,k),cor,k);g.fill(DP[i].p,'evenodd');g.lineWidth=trazo/sc;g.strokeStyle='rgba(85,32,42,.55)';g.stroke(DP[i].p)}
 g.globalAlpha=1;if(ds.sel>=0){g.lineWidth=2.4/sc;g.strokeStyle='#111';g.stroke(DP[ds.sel].p)}
 $('d-leg').innerHTML=k[0]==='l'?[1,2,3,4,0].map(j=>`<li><i style="background:${LCOL[j]}"></i>${LNOM[j]}</li>`).join(''):[0,1,2,3,4].map(j=>{const a=j?cor[j-1]:0,b=j<4?cor[j]:null;return `<li><i style="background:${DCOL[j]}"></i>${j===0?'hasta '+f(b,k.endsWith('n')?0:1):j===4?'más de '+f(a,k.endsWith('n')?0:1):f(a,k.endsWith('n')?0:1)+' a '+f(b,k.endsWith('n')?0:1)}</li>`}).join('')+(k[0]==='l'?'':'<li><i style="background:#f7f4ee"></i>0</li><li><i style="background:#d7cfc2"></i>&lt;5 (oculto)</li>');
 const vals=idx.map(i=>[i,dval(i,k)]),n5=vals.filter(z=>z[1]!=null&&z[1]>0).length,tot=idx.reduce((s,i)=>s+Math.max(0,k.startsWith('tb')?DIS.tb3[i]:DIS.den26[i]),0);
 const mo=ZX&&(k==='l1'?ZX.moran.tb:k==='l2'?ZX.moran.dn:null);$('d-res').textContent=(mo?`Moran global ${f(mo.I,2)} (p < 0,001): los distritos vecinos se parecen. `:'')+`${DIND[k][0]} (${DIND[k][1]}). ${idx.length} distritos${ds.dep==='0'?'':' de '+DIS.dep[idx[0]]}`+(k[0]==='l'||k[0]==='i'?(k[0]==='l'?`; ${idx.filter(i=>dval(i,k)===1).length} en clúster Alto-Alto y ${idx.filter(i=>dval(i,k)===2).length} Bajo-Bajo.`:'; sin índice si faltan más de un criterio.'):`; ${n5} con 5 o más casos. Suma de distritos con 5 o más casos: ${f(tot,0)}.`);
 const lk=k[0]==='l',top=(lk?idx.filter(i=>dval(i,k)===1).map(i=>[i,k==='l1'?ZX.dis.tbr[i]:ZX.dis.d26[i]]):vals.filter(z=>z[1]!=null&&z[1]>0)).sort((a,b)=>b[1]-a[1]).slice(0,15);const kt=lk?(k==='l1'?'tbr':'dnr'):k;
 $('d-tab').innerHTML=tbl('Distrito|Provincia|Departamento|'+(lk?'Tasa suavizada (por 100 mil), clúster Alto-Alto':DIND[k][0])+'|Población',top.map(([i,v])=>[`<button class="link" data-dd="${i}">${esc(DIS.nom[i])}</button>`,esc(DIS.prov[i]),esc(DIS.dep[i]),f(v,kt.endsWith('n')?0:(k[0]==='i'?0:1)),f(k.startsWith('dn')||k==='l2'?DIS.pob26[i]:DIS.pob[i],0)]));
 const s=ds.sel;$('d-pan').innerHTML=s<0?'<p class="mute">Toque un distrito del mapa o de la tabla para ver su detalle.</p>':`<h3>${esc(DIS.nom[s])}</h3><p class="mute">${esc(DIS.prov[s])} · ${esc(DIS.dep[s])} · ubigeo ${DIS.ub[s]}</p><div class="metrics"><div class="metric"><small>Población 2024</small><strong>${f(DIS.pob[s],0)}</strong></div><div class="metric"><small>Tasa de TB 2023–25</small><strong>${dfmt(dval(s,'tbr'),'tbr')}</strong></div><div class="metric"><small>Tasa de dengue 2026</small><strong>${dfmt(dval(s,'dnr'),'dnr')}</strong></div></div>`+tbl('Año|Casos de TB',DIS.anios.map((a,j)=>[a,DIS.tb[s][j]===-1?'<5':DIS.tb[s][j]]))+`<p class="note">Dengue 2026: ${dfmt(dval(s,'dnn'),'dnn')} casos.</p>`;
}
// ===== Respuestas, desplazamiento y priorización =====
let ZX={{INDICES}};
const OUTN={sri:'Sintomáticos respiratorios identificados',srex:'Sintomáticos examinados',atenc:'Atenciones en mayores de 15 años',dx:'Diagnósticos de TB registrados',capt:'Captación (identificados por atención)',exam:'Examen (examinados por identificado)'};
const LCOL=['#f1efe9','#b2182b','#2166ac','#92c5de','#f4a582'],LNOM=['No significativo','Alto-Alto','Bajo-Bajo','Bajo-Alto','Alto-Bajo'];
const pcx=r=>{const p=(r.rr-1)*100;return (p>0?'+':'')+f(p,1)+' % (IC 95 %: '+f((r.lo-1)*100,1)+' a '+f((r.hi-1)*100,1)+')'};
function idxPuntaje(C,w,a,b){const n=C[0].length,out=new Array(n);for(let i=0;i<n;i++){let s=0,t=0,k=0;for(let j=a;j<b;j++){const v=C[j][i];if(v>=0){s+=v*w[j];t+=w[j];k++}}out[i]=k>=3&&t>0?s/t:null}return out}
function idxIniciar(){if(!ZX||ZX.i1)return;const w=ZX.w0,cd=ZX.crit.map(k=>ZX.dis.C[k]),cp=ZX.crit.map(k=>ZX.dep.C[k]);
 ZX.i1=idxPuntaje(cd,w,0,4);ZX.i2=idxPuntaje(cd,w,4,8);ZX.d1=idxPuntaje(cp,w,0,4);ZX.d2=idxPuntaje(cp,w,4,8)}
function rchart(el,o){
 const W=640,H=o.h||190,L=46,R=10,T=10,B=24,n=o.a.length,m0=o.m0,m1=o.m1,xs=i=>L+(W-L-R)*(i-m0)/Math.max(1,m1-m0),mx=Math.max(1,...o.a.slice(m0,m1+1),...(o.b?o.b.slice(m0,m1+1):[0])),ys=v=>T+(H-T-B)*(1-v/mx);
 let s=`<svg viewBox="0 0 ${W} ${H}" role="img" aria-label="${esc(o.t)}" style="width:100%;height:auto">`;
 if(o.e)for(let i=m0;i<=m1;i++)if(o.e[i])s+=`<rect x="${xs(i)-(W-L-R)/Math.max(1,m1-m0)/2}" y="${T}" width="${(W-L-R)/Math.max(1,m1-m0)}" height="${H-T-B}" fill="#f6c977" opacity=".45"/>`;
 for(let k=0;k<=3;k++){const v=mx*k/3;s+=`<line x1="${L}" x2="${W-R}" y1="${ys(v)}" y2="${ys(v)}" stroke="#e6e3dc"/><text x="${L-4}" y="${ys(v)+4}" text-anchor="end" font-size="10" fill="#666">${v>=1000?f(v/1000,0)+' mil':f(v,0)}</text>`}
 for(let i=m0;i<=m1;i++)if(i%12===0)s+=`<text x="${xs(i)}" y="${H-6}" font-size="10" fill="#666" text-anchor="middle">${ZX.its.meses[i].slice(0,4)}</text>`;
 const pl=(v,c,d)=>`<polyline fill="none" stroke="${c}" stroke-width="${d?1.6:2}" ${d?'stroke-dasharray="5 3"':''} points="${v.slice(m0,m1+1).map((y,i)=>xs(i+m0)+','+ys(y)).join(' ')}"/>`;
 if(o.b)s+=pl(o.b,'#02566c',true);s+=pl(o.a,o.c||'#8c1d2c');return el.innerHTML=s+'</svg>'}
function respRender(){
  if(!ZX||!$('r-met')||!$('r-a').value)return;idxIniciar();const D=ZX.its.did,g=(o,e)=>D.find(r=>r.ind===o&&r.epi===e);
 $('r-met').innerHTML=[['sri','Sintomáticos identificados'],['srex','Sintomáticos examinados'],['dx','Diagnósticos de TB registrados']].map(([o,t])=>`<div class="metric"><small>${t}</small><strong>${f((g(o,2023).rr-1)*100,0)} % · ${f((g(o,2024).rr-1)*100,0)} %</strong><small>epidemias 2023 · 2024</small></div>`).join('');
 const dx3=g('dx',2023),dx4=g('dx',2024),s3=g('sri',2023);
 $('r-head').innerHTML=`<strong>No se observa que el dengue haya desplazado la identificación de sintomáticos respiratorios</strong> (${pcx(s3)} en 2023; ${pcx(g('sri',2024))} en 2024), pero los <strong>diagnósticos de TB registrados bajaron</strong> ${f((1-dx3.rr)*100,0)} % en 2023 (IC 95 %: ${f((1-dx3.hi)*100,0)} a ${f((1-dx3.lo)*100,0)}) y ${f((1-dx4.rr)*100,0)} % en 2024 (${f((1-dx4.hi)*100,0)} a ${f((1-dx4.lo)*100,0)}) en los departamentos con epidemia, frente a los demás. Una caída de diagnósticos no distingue entre menos TB y menos capacidad de detectarla.`;
 const c=st.sel,rows=ZX.its.R.filter(r=>r.cod===c),out=$('r-out').value,m0=(+$('r-a').value-2018)*12,m1=(+$('r-b').value-2018)*12+11,S=ZX.its.ser[c];
 $('r-dep').innerHTML=rows.length?`<strong>${dname(c)}</strong> tuvo epidemia de dengue en ${[...new Set(rows.map(r=>r.epi))].join(' y ')}. `+['sri','dx'].map(o=>rows.filter(r=>r.ind===o).map(r=>`${OUTN[o]} ${r.epi}: razón ${f(r.rr,2)} (${f(r.lo,2)}–${f(r.hi,2)}); brecha ${f(r.brecha,0)} (esperado ${f(r.esp,0)}, observado ${f(r.obs,0)})`).join('. ')).join('. ')+'.':`<strong>${dname(c)}</strong> no tuvo una epidemia de dengue en 2023–2024 según la regla usada, así que no hay efecto que estimar; la serie es solo descriptiva.`;
 const cf=ZX.its.cf[c+'_'+out];$('r-t').textContent=OUTN[out]+(cf?' (línea punteada: lo esperado sin epidemia; franja: meses de epidemia)':' (serie observada)');
 rchart($('r-c1'),{a:S[out],b:cf,e:S.E23.map((v,i)=>v|S.E24[i]),m0,m1,t:OUTN[out]});
 rchart($('r-c2'),{a:S.den,m0,m1,t:'Casos de dengue por mes',c:'#b75879',h:150});
 const solo=$('r-solo').checked,dis=ZX_DIS();const l=[];for(let i=0;i<dis.n;i++){if(solo&&dis.ub[i].slice(0,2)!==c)continue;const a=ZX.i1[i],b=ZX.i2[i];if(a!=null&&b!=null)l.push([i,a,b,(a+b)/2])}l.sort((x,y)=>y[3]-x[3]);
 $('r-pri').innerHTML=tbl('Distrito|Departamento|Índice 1 (necesidad)|Índice 2 (disrupción)|Combinado',l.slice(0,10).map(([i,a,b,z])=>[esc(dis.nom[i]),esc(dis.dep[i]),f(a,0),f(b,0),f(z,0)]))}
function ZX_DIS(){return DIS?{n:DIS.ub.length,ub:DIS.ub,nom:DIS.nom,dep:DIS.dep}:{n:0,ub:[],nom:[],dep:[]}}
function respIniciar(){
 if(respIniciar.ok||!$('r-a'))return;respIniciar.ok=1;const ys=[2018,2019,2020,2021,2022,2023,2024,2025].map(y=>`<option>${y}</option>`).join('');$('r-a').innerHTML=ys;$('r-b').innerHTML=ys;$('r-b').value=2025;
 $('r-out').innerHTML=Object.entries(OUTN).map(([k,v])=>`<option value="${k}">${v}</option>`).join('');$('r-out').value='sri';
 ['r-a','r-b','r-out','r-solo'].forEach(k=>$(k).onchange=()=>{if(+$('r-a').value>+$('r-b').value)$('r-b').value=$('r-a').value;respRender()})}
function itsRender(){
 if(!ZX||!$('i-out'))return;idxIniciar();if(!itsRender.ok){itsRender.ok=1;$('i-out').innerHTML=Object.entries(OUTN).map(([k,v])=>`<option value="${k}">${v}</option>`).join('');$('i-out').value='dx';$('i-out').onchange=itsRender}
 const o=$('i-out').value,nm=Object.fromEntries(ZX.dep.cod.map((c,i)=>[c,ZX.dep.nom[i]]));
 $('i-did').innerHTML=tbl('Resultado|Epidemia|Razón de tasas (IC 95 %)',ZX.its.did.map(r=>[OUTN[r.ind],r.epi,f(r.rr,3)+' ('+f(r.lo,3)+'–'+f(r.hi,3)+')']));
 $('i-tab').innerHTML=tbl('Departamento|Epidemia|Meses|Razón (IC 95 %)|Observado|Esperado|Brecha (IC 95 %)',ZX.its.R.filter(r=>r.ind===o).map(r=>[nm[r.cod],r.epi,r.meses,f(r.rr,2)+' ('+f(r.lo,2)+'–'+f(r.hi,2)+')',f(r.obs,0),f(r.esp,0),f(r.brecha,0)+' ('+f(r.b_lo,0)+' a '+f(r.b_hi,0)+')']));
 $('i-est').innerHTML=tbl('Establecimiento|Distrito|Departamento|Esperado|Observado',ZX.est.map(e=>[esc(e.n),esc(e.d),esc(e.p),f(e.e,0),f(e.o,0)]))}
function priRender(){
 if(!ZX||!$('p-dep'))return;idxIniciar();const l=ZX.dep.nom.map((n,i)=>[n,ZX.d1[i],ZX.d2[i]]).filter(r=>r[1]!=null&&r[2]!=null).map(r=>[...r,(r[1]+r[2])/2]).sort((a,b)=>b[3]-a[3]);
 $('p-dep').innerHTML=tbl('Puesto|Departamento|Índice 1 (necesidad)|Índice 2 (disrupción)|Combinado',l.map((r,i)=>[i+1,r[0],f(r[1],0),f(r[2],0),f(r[3],0)]));
 $('p-w').innerHTML=tbl('Criterio|Índice|Peso inicial (%)',ZX.crit.map((k,i)=>[ZX.nom[i],i<4?'1 · Necesidad':'2 · Disrupción',ZX.w0[i]]))}
{const _r=render;render=function(m){_r(m);try{respRender()}catch(e){}}}

