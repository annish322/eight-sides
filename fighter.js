// Charts and the year filter on a fighter's page. The page already holds the full-career figures, so it reads fine without this.
{const D=JSON.parse($('data').textContent),F=D.fights.map(bout).reverse(),y=f=>+f.day.slice(0,4);
if(D.ranks.length)rankChart($('rankchart'),[{name:D.name,cls:'c1',ranks:D.ranks}],D.divs);
if(F.length){
 const from=$('from'),to=$('to'),first=y(F[0]),last=y(F.at(-1)),years=Array.from({length:last-first+1},(_,i)=>first+i);
 from.innerHTML=to.innerHTML=years.map(v=>`<option>${v}</option>`).join('');to.value=last;$('years').hidden=false;$('charts').hidden=false;
 const result={W:'Win',L:'Loss',D:'Draw',NC:'No contest'},title=f=>`${result[f.res]}, ${f.opp}, ${shortDay(f.day)}`;
 let unit='min',trend='slpm';
 const TREND={slpm:['Significant strikes landed per minute',2,''],sapm:['Significant strikes absorbed per minute',2,''],acc:['Striking accuracy',0,'%'],def:['Strikes avoided',0,'%'],td15:['Takedowns per 15 minutes',2,''],tddef:['Takedowns defended',0,'%'],ctrlpct:['Share of fight time in control',0,'%']};
 $('trend').innerHTML=Object.entries(TREND).map(([k,[l]])=>`<option value="${k}">${l}</option>`).join('');
 // Each fight as a column: own total above the line, the opponent's below it
 const perFight=(el,i,word,min)=>{const L=now.filter(f=>f.me&&f.him),k=f=>unit==='min'?min*60/f.secs:1,d=unit==='min'?1:0;
  columns(el,{digits:d,label:`${word} for and against ${D.name} in ${L.length} fights.`,items:L.map(f=>({x:f.day.slice(0,4),up:[[f.me[i]*k(f),'c1']],down:f.him[i]*k(f),title:title(f),rows:[[fmt(f.me[i]*k(f),d),`${word} by ${D.name}`,'c1'],[fmt(f.him[i]*k(f),d),`${word} by ${f.opp}`,'c2']]}))})};
 let now=F;
 const drawTrend=()=>{const L=now.filter(f=>f.me&&f.him),[l,d,u]=TREND[trend],pts=L.map((_,i)=>i<2?null:{x:i,f:L[i],t:agg(L.slice(i-2,i+1))}).filter(Boolean);
  $('trendnote').textContent=pts.length?`Average of the last three measured fights at each point.`:'This chart needs three fights with recorded statistics.';
  lines($('c-trend'),{digits:d,unit:u,label:`${l}, average of three fights at a time.`,ref:D.med[trend]==null?null:{v:D.med[trend],name:'Current-fighter median'},series:[{cls:'c1',pts:pts.map(p=>({x:p.x,y:p.t[trend],title:`After ${p.f.opp}, ${shortDay(p.f.day)}`,rows:[[fmt(p.t[trend],d,u),l,'c1']]}))}]})};
 const draw=()=>{const a=+from.value,b=+to.value;now=F.filter(f=>y(f)>=a&&y(f)<=b);const t=agg(now),all=a===first&&b===last;
  $('span').textContent=`${all?'Whole UFC career':a===b?a:`${a} to ${b}`}: ${now.length} ${now.length===1?'fight':'fights'}, ${t.W}-${t.L}${t.D?`-${t.D}`:''}${t.NC?` (${t.NC} NC)`:''}. Statistics recorded for ${t.n}.`;
  $('reset').hidden=all;
  $$('[data-k]').forEach(e=>e.textContent=fmt(t[e.dataset.k],+e.dataset.d,e.dataset.u??''));
  const note={acc:`${fmt(t.sl)} landed of ${fmt(t.sa)} thrown`,def:`${fmt(t.osa-t.osl)} avoided of ${fmt(t.osa)} faced`,tdacc:`${fmt(t.tl)} landed of ${fmt(t.ta)} attempted`,tddef:`${fmt(t.ota-t.otl)} stopped of ${fmt(t.ota)} faced`};
  $$('[data-m]').forEach(e=>{const k=e.dataset.m,v=t[k];e.querySelector('b').textContent=fmt(v,0,'%');e.querySelector('.trk i').style.width=(v??0)+'%';e.querySelector('small').textContent=v==null?'No attempts recorded':note[k]});
  if($('targets'))split($('targets'),[['Head',t.head],['Body',t.body],['Legs',t.leg]]);
  split($('methods'),[['Knockout',t.ko],['Submission',t.subw],['Decision',t.dec],...(t.other?[['Other',t.other]]:[])]);
  split($('losses'),(L=>[['Knockout',L('ko')],['Submission',L('sub')],['Decision',L('dec')],...(L('other')?[['Other',L('other')]]:[])])(h=>now.filter(f=>f.res==='L'&&f.how===h).length));
  perFight($('c-strikes'),1,'Significant strikes',1);perFight($('c-td'),3,'Takedowns',15);
  const byYear=years.filter(v=>v>=a&&v<=b);
  columns($('c-active'),{label:`UFC fights each year from ${a} to ${b}.`,items:now.length?byYear.map(v=>{const n=r=>now.filter(f=>y(f)===v&&(r==='W')===(f.res==='W')).length;return {x:v,up:[[n('W'),'c1'],[n(''),'c4']],title:String(v),rows:[[n('W'),'wins','c1'],[n(''),'losses, draws and no contests','c4']]}}):[]});
  let run=0;lines($('c-career'),{label:'Wins minus losses after each UFC fight.',series:[{cls:'c1',step:true,pts:now.map((f,i)=>{run+=f.res==='W'?1:f.res==='L'?-1:0;return {x:i,y:run,title:title(f),rows:[[(run>0?'+':'')+run,'wins minus losses','c1'],[f.method,'','']]}})}]});
  drawTrend();
  $$('#fights tr[data-y]').forEach(r=>r.hidden=+r.dataset.y<a||+r.dataset.y>b)};
 from.addEventListener('change',()=>{if(+to.value<+from.value)to.value=from.value;draw()});to.addEventListener('change',()=>{if(+to.value<+from.value)from.value=to.value;draw()});
 $('reset').addEventListener('click',()=>{from.value=first;to.value=last;draw();from.focus()});
 $('trend').addEventListener('change',e=>{trend=e.target.value;drawTrend()});
 $$('[data-unit]').forEach(b=>b.addEventListener('click',()=>{unit=b.dataset.unit;$$('[data-unit]').forEach(x=>x.setAttribute('aria-pressed',x===b));$('tdunit').textContent=unit==='min'?'per 15 minutes':'total in the fight';$('stunit').textContent=unit==='min'?'per minute':'total in the fight';perFight($('c-strikes'),1,'Significant strikes',1);perFight($('c-td'),3,'Takedowns',15)}));
 draw()}}
