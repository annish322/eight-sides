// Behaviour for every page. Pages work without it, apart from Compare and the company reports.
const $=i=>document.getElementById(i),$$=(s,r=document)=>[...r.querySelectorAll(s)];
const esc=s=>String(s).replace(/[&<>"']/g,c=>`&#${c.charCodeAt(0)};`);
const fold=s=>s.normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase().replace(/[łøđı]/g,c=>({ł:'l',ø:'o',đ:'d',ı:'i'}[c]));

// Menu on small screens
$('burger').addEventListener('click',e=>{const on=e.target.getAttribute('aria-expanded')!=='true';e.target.setAttribute('aria-expanded',on);e.target.textContent=on?'Close':'Menu';$('nav').classList.toggle('open',on)});
$('nav').addEventListener('click',e=>{if(e.target.closest('a')&&$('nav').classList.contains('open'))$('burger').click()});
addEventListener('keydown',e=>{if(e.key==='Escape'){if($('nav').classList.contains('open')){$('burger').click();$('burger').focus()}else document.activeElement?.blur?.()}});

// A photo that fails to load becomes initials
const mono=i=>{const s=document.createElement('span');s.className='ph mono';s.setAttribute('role','img');s.setAttribute('aria-label',i.alt+', photo unavailable');const w=i.alt.split(/[\s-]+/);s.textContent=w[0][0]+(w.length>1?w.at(-1)[0]:'');i.replaceWith(s)};
document.addEventListener('error',e=>{if(e.target.matches?.('img.ph'))mono(e.target)},true);
$$('img.ph').forEach(i=>{if(i.complete&&!i.naturalWidth&&i.src&&i.loading!=='lazy')mono(i)});

// Say so if the daily update has stopped
if(Date.now()-new Date($('stamp').dateTime)>4*864e5)$('stale').hidden=false;

// Rankings and history: the address picks the division
if($('filter')){const F=$('filter'),all=[...F.children],show=()=>{const h=location.hash.slice(1),champ=h==='champions',hit=all.filter(s=>s.id===h||s.dataset.g===h);
  const on=hit.length?hit:h===''&&F.dataset.first?[all[0]]:all;all.forEach(s=>s.hidden=!on.includes(s));F.classList.toggle('only',champ);
  const now=h||(F.dataset.first??'all');$$('.chips a').forEach(a=>a.hash==='#'+now?a.setAttribute('aria-current','true'):a.removeAttribute('aria-current'))};
 addEventListener('hashchange',()=>{show();scrollTo(0,0)});show();if(location.hash)requestAnimationFrame(()=>scrollTo(0,0))}

// Directories: search, division, first letter, sorting
if($('dir')){const D=$('dir'),li=$$('li',D),what=$('n').textContent.split(' ').pop();let letter='';
 const draw=()=>{const q=fold($('q').value).split(/[^a-z0-9]+/).filter(Boolean),d=$('d')?.value??'';let n=0;
  li.forEach(x=>{const on=q.every(w=>x.dataset.q.includes(w))&&(!d||x.dataset.d===d)&&(!letter||x.dataset.l===letter);x.hidden=!on;n+=on});
  $$('.yr',D).forEach(y=>y.hidden=!y.querySelector('li:not([hidden])'));
  $('n').textContent=n?`${n.toLocaleString('en-US')} ${n===1?what.slice(0,-1):what}`:`No ${what} match. Try fewer letters${$('d')?' or another division':''}.`};
 $('tools').addEventListener('submit',e=>e.preventDefault());$('q').addEventListener('input',draw);$('d')?.addEventListener('change',draw);
 const orig=[...li];$('s')?.addEventListener('change',e=>{const k=e.target.value,up=k==='r';D.append(...(k==='l'?orig:[...orig].sort((a,b)=>(a.dataset[k]-b.dataset[k])*(up?1:-1))))});
 $('az')?.addEventListener('click',e=>{const l=e.target.dataset.l;if(!l)return;letter=letter===l?'':l;$$('button',$('az')).forEach(b=>b.setAttribute('aria-pressed',b.dataset.l===letter));draw()});
 if($('q').value||$('d')?.value)draw()}

// Compare
if($('compare')){const box=$('compare'),msg=$('msg'),label={},slug={};
 const load=async s=>{const r=await fetch(`fighters/${s}.html`);if(!r.ok)throw Error(r.status);return JSON.parse(new DOMParser().parseFromString(await r.text(),'text/html').getElementById('data').textContent)};
 const na='<span class="dim">Not available</span>',num=(v,d,u='')=>v==null?na:v.toFixed(d)+u;
 const photo=f=>f.thumb?`<img class="ph" src="${esc(f.thumb)}" alt="${esc(f.name)}">`:`<span class="ph mono" role="img" aria-label="${esc(f.name)}, no free photo available">${esc(f.name.split(' ').map(w=>w[0]).filter((_,i,a)=>!i||i===a.length-1).join(''))}</span>`;
 const row=(t,a,b,d=0,u='',max)=>{const m=max??(Math.max(a??0,b??0)||1),bar=(v,c)=>`<i class="${c}" style="width:${v==null?0:Math.min(100,v/m*100)}%"></i>`;
  return `<div class="vs"><b>${num(a,d,u)}</b><span>${t}</span><b>${num(b,d,u)}</b><div class="l">${bar(a,'a')}</div><div class="r">${bar(b,'b')}</div></div>`};
 const AX=['Striking volume','Striking accuracy','Strikes avoided','Takedown rate','Takedowns defended','Submission attempts'];
 const radar=(A,B)=>{if(!A.pct||!B.pct||[...A.pct,...B.pct].includes(null))return `<p class="dim">The style chart needs at least three measured fights and a value on every measure for both fighters. ${esc([A,B].filter(f=>!f.pct||f.pct.includes(null)).map(f=>f.name).join(' and '))} ${[A,B].filter(f=>!f.pct||f.pct.includes(null)).length>1?'don’t':'doesn’t'} have that yet.</p>`;
  const P=(i,r)=>{const t=Math.PI*(i/3-.5);return [(210+130*r*Math.cos(t)).toFixed(1),(170+130*r*Math.sin(t)).toFixed(1)]},poly=v=>v.map((x,i)=>P(i,x/100).join()).join(' ');
  const shape=(f,c)=>`<polygon class="${c}" points="${poly(f.pct)}"/>`+f.pct.map((v,i)=>{const [x,y]=P(i,v/100);return `<circle class="${c}" cx="${x}" cy="${y}" r="5"><title>${esc(f.name)}, ${AX[i].toLowerCase()}: higher than ${v}% of current fighters</title></circle>`}).join('');
  return `<figure class="radar"><svg viewBox="0 0 420 340" role="img" aria-label="Style chart comparing ${esc(A.name)} and ${esc(B.name)}. The same figures are in the table below.">${[.25,.5,.75,1].map(r=>`<polygon class="grid" points="${AX.map((_,i)=>P(i,r).join()).join(' ')}"/>`).join('')}${shape(B,'b')}${shape(A,'a')}${AX.map((t,i)=>{const [x,y]=P(i,1.13),w=t.split(' ');return `<text x="${x}" y="${+y+(i===0?2:i===3?10:0)}" text-anchor="${i%3===0?'middle':i<3?'start':'end'}">${i%3===0?t:`<tspan x="${x}">${w[0]}</tspan><tspan x="${x}" dy="16">${w.slice(1).join(' ')}</tspan>`}</text>`}).join('')}</svg>
  <figcaption><span><i class="a"></i>${esc(A.name)}</span><span><i class="b"></i>${esc(B.name)}</span><p class="dim">Each point is the share of current UFC fighters this fighter beats on that measure. Further out is higher.</p></figcaption></figure>
  <details><summary>Show as a table</summary><table><thead><tr><th>Measure</th><th>${esc(A.name)}</th><th>${esc(B.name)}</th></tr></thead><tbody>${AX.map((t,i)=>`<tr><td>${t}</td><td>${A.pct[i]}%</td><td>${B.pct[i]}%</td></tr>`).join('')}</tbody></table></details>`};
 const fl=(o,s)=>s?`<a href="fighters/${s}.html">${esc(o)}</a>`:esc(o);
 const line=x=>`<li><span class="r ${{Win:'W',Loss:'L',Draw:'D'}[x[0]]??'NC'}">${x[0]}</span><span>${fl(x[1],x[2])}<br><span class="dim">${esc(x[3])}, <a href="events/${x[5]}.html">${esc(x[4])}</a>, ${x[6]}</span></span></li>`;
 const clock=s=>s==null?na:`${Math.floor(s/60)}:${String(s%60).padStart(2,'0')}`;
 const draw=(A,B)=>{const a=A.stats??{},b=B.stats??{},met=A.fights.filter(x=>x[2]===B.slug),opp=new Set(B.fights.map(x=>x[2]).filter(Boolean)),both=[...new Map(A.fights.filter(x=>opp.has(x[2])).map(x=>[x[2],x[1]]))];
  const head=(f,c)=>`<div class="${c}">${photo(f)}<h2><a href="fighters/${f.slug}.html">${esc(f.name)}</a></h2><p>${esc(f.div??'Division not available')}</p><p class="rec">${f.record?esc(f.record):`${esc(f.ufc)} in the UFC`}</p></div>`;
  const text=(t,x,y)=>`<div class="vs text"><b>${x}</b><span>${t}</span><b>${y}</b></div>`,titles=f=>f.titles.length?f.titles.map(esc).join(', ')+(f.defs?` (${f.defs} ${f.defs===1?'defense':'defenses'})`:''):'None';
  $('result').innerHTML=`<div class="duel">${head(A,'a')}${head(B,'b')}</div>
  ${met.length?`<h2>They have met ${met.length===1?'once':met.length===2?'twice':met.length+' times'}</h2><p class="dim">Results for ${esc(A.name)}</p><ul class="hist">${met.map(line).join('')}</ul>`:''}
  <h2>Style</h2>${radar(A,B)}
  <h2>Record</h2>${text('Career record',A.record?esc(A.record):na,B.record?esc(B.record):na)}${text('UFC record',esc(A.ufc),esc(B.ufc))}${text('UFC titles won',titles(A),titles(B))}${row('UFC fights',A.bouts,B.bouts)}${row('Knockout wins',A.how[0],B.how[0])}${row('Submission wins',A.how[1],B.how[1])}${row('Decision wins',A.how[2],B.how[2])}${text('Average UFC fight, minutes',clock(A.secs),clock(B.secs))}
  <h2>Striking</h2>${row('Significant strikes landed per minute',a.slpm,b.slpm,2)}${row('Significant strikes landed, total',a.sl,b.sl)}${row('Striking accuracy',a.acc,b.acc,0,'%',100)}${row('Strikes avoided',a.def,b.def,0,'%',100)}${row('Strikes absorbed per minute',a.sapm,b.sapm,2)}${row('Knockdowns scored',a.kd,b.kd)}
  <h2>Grappling</h2>${row('Takedowns per 15 minutes',a.td15,b.td15,2)}${row('Takedown accuracy',a.tdacc,b.tdacc,0,'%',100)}${row('Takedowns defended',a.tddef,b.tddef,0,'%',100)}${row('Submission attempts per 15 minutes',a.sub15,b.sub15,2)}${row('Fight time in control',a.ctrlpct,b.ctrlpct,0,'%',100)}
  <p class="dim">UFC fights only: ${a.n??0} measured for ${esc(A.name)}, ${b.n??0} for ${esc(B.name)}.</p>
  <h2>Shared opponents</h2>${both.length?`<div class="wide" tabindex="0" role="region" aria-label="Shared opponents"><table><thead><tr><th>Opponent</th><th>${esc(A.name)}</th><th>${esc(B.name)}</th></tr></thead><tbody>${both.map(([s,n])=>`<tr><td>${fl(n,s)}</td>${[A,B].map(f=>`<td>${f.fights.filter(x=>x[2]===s).map(x=>`${x[0]}, ${esc(x[3])}, ${x[6].slice(-4)}`).join('<br>')}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`:'<p>They have not fought any of the same people in the UFC.</p>'}
  <h2>Recent fights</h2><div class="two">${[A,B].map(f=>`<div><h3>${esc(f.name)}</h3>${f.fights.length?`<ul class="hist">${f.fights.slice(0,5).map(line).join('')}</ul>`:'<p>No UFC fights yet.</p>'}</div>`).join('')}</div>`;
  document.title=`${A.name} vs. ${B.name}: stats compared | Eight Sides`};
 let turn=0;
 const run=async(a,b,push)=>{if(a===b){msg.textContent='Pick two different fighters.';return}
  const me=++turn;msg.textContent='Loading statistics…';
  try{const [A,B]=await Promise.all([load(a),load(b)]);if(me!==turn)return;$('a').value=label[a]??A.name;$('b').value=label[b]??B.name;draw(A,B);msg.textContent='';if(push)history.pushState(null,'',`?a=${a}&b=${b}`)}
  catch{if(me===turn)msg.textContent='The statistics didn’t load. Check your connection and select Compare again.'}};
 const fromUrl=()=>{const p=new URLSearchParams(location.search),ok=s=>/^[a-z0-9-]+$/.test(s??'')&&label[s]?s:null,a=ok(p.get('a')),b=ok(p.get('b'));
  if(a&&!b){$('a').value=label[a];$('result').innerHTML='';msg.textContent=`Now pick someone to compare with ${label[a]}.`;$('b').value='';$('b').focus();return}
  run(a??box.dataset.a,b??box.dataset.b)};
 fetch('data/fighters.json').then(r=>{if(!r.ok)throw 0;return r.json()}).then(L=>{L.forEach(([s,n])=>{label[s]=n;slug[fold(n)]=s});$('names').innerHTML=L.map(([,n])=>`<option value="${esc(n)}">`).join('');fromUrl()}).catch(()=>{msg.textContent='The fighter list didn’t load. Check your connection and reload the page.'});
 addEventListener('popstate',fromUrl);
 $('pick').addEventListener('submit',e=>{e.preventDefault();const [a,b]=['a','b'].map(i=>slug[fold($(i).value.trim())]);
  if(!a||!b){msg.textContent=`We don’t have UFC fights for “${$(a?'b':'a').value}”. Choose a name from the list.`;$(a?'b':'a').focus();return}run(a,b,true)});
}

// Practice scorecard: each round is null or [first, second]
if($('card')){let sc=[null,null,null,null,null];const opts=[[10,8],[10,9],[9,10],[8,10]];
 $('card').innerHTML='<div class="t a"><small>First fighter</small><span id="tr">0</span></div><div class="t b"><small>Second fighter</small><span id="tb">0</span></div>'+
  sc.map((_,r)=>`<div class="rd"><b>Round ${r+1}</b>${opts.map((o,k)=>`<button type="button" class="${k<2?'a':'b'}" data-r="${r}" data-k="${k}" aria-label="Round ${r+1}, ${k<2?'first':'second'} fighter wins 10 to ${Math.min(...o)}">${o.join('–')}</button>`).join('')}</div>`).join('')+
  '<div class="verdict"><span id="say" aria-live="polite"></span><button type="button" class="btn" id="clear">Clear card</button></div>';
 const draw=()=>{const t=[0,1].map(j=>sc.reduce((a,s)=>a+(s?s[j]:0),0)),n=sc.filter(Boolean).length;$('tr').textContent=t[0];$('tb').textContent=t[1];
  $('say').textContent=!n?'Pick a score for round 1 to start.':`After ${n} scored round${n>1?'s':''}: ${t[0]===t[1]?'even':`${t[0]>t[1]?'first':'second'} fighter leads by ${Math.abs(t[0]-t[1])}`}.`;
  $$('.rd button').forEach(b=>{const on=sc[b.dataset.r]?.join()===opts[b.dataset.k].join();b.classList.toggle('on',on);b.setAttribute('aria-pressed',on)})};
 $('card').addEventListener('click',e=>{const b=e.target.closest('button');if(!b)return;if(b.id==='clear')sc=sc.map(()=>null);else{const o=opts[b.dataset.k],r=b.dataset.r;sc[r]=sc[r]?.join()===o.join()?null:o}draw()});draw()}
