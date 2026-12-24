// Company reports. The full data arrives encrypted in company-data.js and opens only with an access code.
{
const $=i=>document.getElementById(i);
const by=Object.fromEntries(FIGHTERS.map(f=>[f.id,f]));
const esc=s=>String(s).replace(/[&<>"']/g,c=>`&#${c.charCodeAt(0)};`);
const plain=s=>s.normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase();
const KEY='eight-sides-access';
const store={get(){try{return localStorage.getItem(KEY)}catch{return null}},set(v){try{v?localStorage.setItem(KEY,v):localStorage.removeItem(KEY)}catch{}}};
let open=null; // decrypted data, once unlocked

// ---- Figures worked out from a fighter's UFC bouts, newest first
const surname=id=>id==='zhang'?'zhang':id==='saint-denis'?'saint denis':plain(by[id].name).split(' ').pop();
const secs=b=>{const m=/^(\d+):(\d\d)/.exec(b.tm);return m&&+b.rd?(b.rd-1)*300+ +m[1]*60+ +m[2]:null};
const days=(a,b)=>Math.round((new Date(b)-new Date(a))/864e5);
const bouts=raw=>raw.split('\n').map(l=>{const [r,opp,how,ev,date,rd,tm,loc,note]=l.split('\t');return {r,opp,how,ev,date,rd,tm,loc,note:note||''}});
const isFinish=b=>/^(KO|TKO|Submission|Technical Submission)/.test(b.how);
const isTitle=b=>/UFC [^.]*Championship/.test(b.note)&&!/^Later/.test(b.note);
const pct=(a,b)=>b?Math.round(a/b*100):null;
const figures=(id,raw)=>{const B=bouts(raw),W=B.filter(b=>b.r==='Win'),L=B.filter(b=>b.r==='Loss'),me=surname(id);
 const now=new Date().toISOString().slice(0,10),two=new Date();two.setFullYear(two.getFullYear()-2);const since=two.toISOString().slice(0,10);
 const gaps=B.slice(0,-1).map((b,i)=>days(B[i+1].date,b.date)),times=B.map(secs).filter(t=>t!==null),title=B.filter(isTitle);
 const places={};B.forEach(b=>{const p=b.loc.split(',').map(x=>x.trim()),c=p.pop(),k=places[c]??={n:0,w:0,cities:new Set()};k.n++;if(b.r==='Win')k.w++;k.cities.add(p[0])});
 return {id,B,W,L,n:B.length,first:B.at(-1),latest:B[0],since:days(B[0].date,now),recent:B.filter(b=>b.date>=since).length,
  gap:gaps.length?Math.round(gaps.reduce((a,b)=>a+b)/gaps.length):null,longest:gaps.length?Math.max(...gaps):null,
  cage:times.reduce((a,b)=>a+b,0),avg:times.length?times.reduce((a,b)=>a+b)/times.length:0,
  fin:W.filter(isFinish).length,r1:W.filter(b=>isFinish(b)&&b.rd==='1').length,stopped:L.filter(isFinish).length,distance:B.filter(b=>/^Decision/.test(b.how)).length,
  bonus:B.reduce((a,b)=>a+(b.note.match(/(Performance|Fight|Knockout|Submission) of the Night/g)||[]).length,0),
  title,heads:B.filter(b=>/:.* vs/.test(b.ev)&&plain(b.ev.split(':').slice(1).join(':')).includes(me)).length,
  missed:B.filter(b=>plain(b.note).includes(me+' missed weight')),points:B.filter(b=>plain(b.note).includes(me+' was deducted')),
  places:Object.entries(places).sort((a,b)=>b[1].n-a[1].n)}};
const clock=s=>`${Math.floor(s/60)}:${String(Math.round(s%60)).padStart(2,'0')}`;
const hrs=s=>s>=3600?`${Math.floor(s/3600)} hr ${Math.round(s%3600/60)} min`:`${Math.round(s/60)} min`;
const nice=d=>{const [y,m,x]=d.split('-');return new Date(y,m-1,x).toLocaleDateString('en-US',{month:'short',day:'numeric',year:'numeric'})};
const count=(n,w)=>`${n} ${w}${n===1?'':'s'}`;
const rec=(w,l,o=0)=>`${w}-${l}${o?`-${o}`:''}`;

// ---- One fighter's report
const report=(id,raw)=>{const f=figures(id,raw),x=by[id],tw=f.title.filter(b=>b.r==='Win').length,tl=f.title.filter(b=>b.r==='Loss').length;
 const nx=x.next&&new Date(x.next[2]+'T23:59')>new Date()?`${by[x.next[0]]?.name??x.next[0]}, ${x.next[1]}, ${nice(x.next[2])}`:'None announced';
 const list=r=>`<dl class="facts">${r.map(([a,b])=>`<dt>${a}</dt><dd>${b}</dd>`).join('')}</dl>`;
 return `<div class="rep"><div><h3>Exposure</h3><p>How much of an audience a partner reaches.</p>${list([['UFC fights',`${f.n} (${f.W.length} won, ${f.L.length} lost)`],['Time in the cage',hrs(f.cage)],['Average fight',`${clock(f.avg)} minutes`],['Title fights',f.title.length?`${f.title.length} (${tw} won, ${tl} lost)`:'None'],['Fight Nights headlined',f.heads],['Performance bonuses',f.bonus]])}</div>
 <div><h3>Availability</h3><p>How often they compete, and when they are next seen.</p>${list([['Last fight',`${nice(f.latest.date)}, ${count(f.since,'day')} ago`],['Next fight',esc(nx)],['Fights in the past 2 years',f.recent],['Average gap between fights',f.gap===null?'Only one fight so far':count(f.gap,'day')],['Longest gap',f.longest===null?'Only one fight so far':count(f.longest,'day')],['UFC debut',nice(f.first.date)]])}</div>
 <div><h3>Fight style</h3><p>What a broadcaster or sponsor can expect on the night.</p>${list([['Wins by finish',f.W.length?`${f.fin} of ${f.W.length} (${pct(f.fin,f.W.length)}%)`:'No wins yet'],['First-round finishes',f.r1],['Fights that went to the judges',`${pct(f.distance,f.n)}%`],['Times stopped',f.stopped],['Last five, newest first',f.B.slice(0,5).map(b=>b.r).join(', ')]])}</div>
 <div><h3>Reliability</h3><p>Problems that can cost a card or a campaign.</p>${list([['Missed weight',f.missed.length?`${count(f.missed.length,'time')}, last on ${nice(f.missed[0].date)}`:'None recorded'],['Points deducted',f.points.length?`${count(f.points.length,'time')}, last on ${nice(f.points[0].date)}`:'None recorded']])}</div></div>
 <h3 class="gap">Where they have fought</h3><div class="wide"><table><thead><tr><th>Country</th><th>Fights</th><th>Won</th><th>Cities</th></tr></thead><tbody>${f.places.map(([c,p])=>`<tr><td>${esc(c)}</td><td>${p.n}</td><td>${p.w}</td><td>${[...p.cities].map(esc).join(', ')}</td></tr>`).join('')}</tbody></table></div>
 <details><summary>Every UFC fight (${f.n})</summary><div class="wide"><table><thead><tr><th>Date</th><th>Result</th><th>Opponent</th><th>Method</th><th>Ended</th><th>Event</th><th>Place</th><th>Notes</th></tr></thead><tbody>${f.B.map(b=>`<tr><td>${nice(b.date)}</td><td>${b.r}</td><td>${esc(b.opp)}</td><td>${esc(b.how)}</td><td>${b.rd?`R${esc(b.rd)}, ${esc(b.tm)}`:''}</td><td>${esc(b.ev)}</td><td>${esc(b.loc)}</td><td>${esc(b.note)}</td></tr>`).join('')}</tbody></table></div></details>`};

// ---- Unlocking
const un64=s=>Uint8Array.from(atob(s),c=>c.charCodeAt(0));
const unlock=async code=>{const e=new TextEncoder(),base=await crypto.subtle.importKey('raw',e.encode(code.toUpperCase().replace(/[^A-Z0-9]/g,'')),'PBKDF2',false,['deriveBits']);
 const k=await crypto.subtle.deriveBits({name:'PBKDF2',hash:'SHA-256',salt:un64(PRO.salt),iterations:PRO.rounds},base,512),iv=un64(PRO.iv),data=un64(PRO.data);
 const both=new Uint8Array(iv.length+data.length);both.set(iv);both.set(data,iv.length);
 const mk=await crypto.subtle.importKey('raw',k.slice(32),{name:'HMAC',hash:'SHA-256'},false,['verify']);
 if(!await crypto.subtle.verify('HMAC',mk,un64(PRO.mac),both))return null;
 const ak=await crypto.subtle.importKey('raw',k.slice(0,32),'AES-CBC',false,['decrypt']);
 return JSON.parse(new TextDecoder().decode(await crypto.subtle.decrypt({name:'AES-CBC',iv},ak,data)))};

// ---- Company page
const buy=()=>PAYMENT_LINK?`<a class="btn" href="${esc(PAYMENT_LINK)}">Buy access${PRICE?` for ${esc(PRICE)}`:''}</a>`:'<p class="soon">Sales aren’t open yet. If you already have a code, enter it here.</p>';
const COLS=[['Fighter',f=>by[f.id].name],['Division',f=>by[f.id].div],['UFC record',f=>rec(f.W.length,f.L.length,f.n-f.W.length-f.L.length),f=>f.W.length/f.n],['Fights in 2 years',f=>f.recent],['Days since last',f=>f.since],['Average gap, days',f=>f.gap??''],['Cage minutes',f=>Math.round(f.cage/60)],['Finish rate',f=>f.W.length?pct(f.fin,f.W.length)+'%':'',f=>f.W.length?f.fin/f.W.length:-1],['Bonuses',f=>f.bonus],['Title fights',f=>f.title.length],['Headlined',f=>f.heads],['Weight misses',f=>f.missed.length],['Countries',f=>f.places.length]];
let sort=6,down=true,where='',div='';
const desk=()=>{
 if(!open){$('desk').innerHTML=`<div class="gate"><div><h2>Full access</h2><ul><li>Reports on ${PRO.fighters} fighters, built from all ${PRO.bouts} of their UFC bouts</li><li>One table to compare and sort them on exposure, activity and reliability</li><li>A market filter showing who has fought in a country</li><li>A spreadsheet download of every figure</li></ul></div>
 <form id="gate">${buy()}<label for="code">Access code<input id="code" autocomplete="off" spellcheck="false" autocapitalize="characters" required></label><button class="btn${PAYMENT_LINK?' plain':''}">Unlock</button><p id="gatemsg" role="status"></p></form></div>
 <h2 class="gap">Sample report: Justin Gaethje</h2><p>Every fighter’s report has the same sections. This one is free.</p>${report('gaethje',SAMPLE.gaethje)}${src}`;return}
 const all=Object.entries(open).map(([id,raw])=>figures(id,raw)),lands=[...new Set(all.flatMap(f=>f.places.map(p=>p[0])))].sort();
 $('desk').innerHTML=`<div class="tools three"><label for="cw">Has fought in<select id="cw"><option value="">Any country</option>${lands.map(l=>`<option${l===where?' selected':''}>${esc(l)}</option>`).join('')}</select></label><label for="cd">Division<select id="cd"><option value="">All divisions</option>${Object.keys(DIVISIONS).map(l=>`<option${l===div?' selected':''}>${l}</option>`).join('')}</select></label><div class="row end"><button type="button" class="btn" id="csv">Download spreadsheet</button><button type="button" class="btn plain" id="lock">Lock again</button></div></div>
 <p id="cn" aria-live="polite"></p><div class="wide"><table class="cmp"><thead><tr id="ch"></tr></thead><tbody id="cb"></tbody></table></div>
 <p class="note">Select a column heading to sort. Select a fighter for the full report. “Headlined” counts Fight Night cards named after the fighter; numbered events are not included.</p>${src}`;
 const rows=()=>{const v=c=>c[2]||c[1],c=COLS[sort];const hit=all.filter(f=>(!div||by[f.id].div===div)&&(!where||f.places.some(p=>p[0]===where)));
  return hit.sort((a,b)=>{const x=v(c)(a),y=v(c)(b);return (typeof x==='string'&&typeof y==='string'?x.localeCompare(y):x-y)*(down?-1:1)})};
 const draw=()=>{const r=rows();$('cn').textContent=r.length?`${count(r.length,'fighter')}${where?` with a UFC fight in ${where}`:''}`:'No fighters match. Choose another country or division.';
  $('ch').innerHTML=COLS.map((c,i)=>`<th aria-sort="${i===sort?(down?'descending':'ascending'):'none'}"><button type="button" data-c="${i}">${c[0]}</button></th>`).join('');
  $('cb').innerHTML=r.map(f=>`<tr>${COLS.map((c,i)=>`<td>${i?c[1](f):`<a href="#fighter-${f.id}">${by[f.id].name}</a>`}</td>`).join('')}</tr>`).join('')};
 $('ch').addEventListener('click',e=>{const b=e.target.closest('button');if(!b)return;const i=+b.dataset.c;if(i===sort)down=!down;else{sort=i;down=i>1}draw();$('ch').querySelector(`[data-c="${i}"]`).focus()});
 $('cw').addEventListener('input',e=>{where=e.target.value;draw()});$('cd').addEventListener('input',e=>{div=e.target.value;draw()});
 $('csv').addEventListener('click',()=>{const q=s=>`"${String(s).replace(/"/g,'""')}"`,t=[COLS.map(c=>q(c[0])).join(','),...rows().map(f=>COLS.map(c=>q(c[1](f))).join(','))].join('\r\n');
  const a=document.createElement('a');a.href=URL.createObjectURL(new Blob(['\ufeff'+t],{type:'text/csv'}));a.download='ufc-fighter-data.csv';a.click();setTimeout(()=>URL.revokeObjectURL(a.href),1e3)});
 $('lock').addEventListener('click',()=>{open=null;store.set(null);desk();scrollTo(0,0)});
 draw()};
const src='<p class="note">Figures are worked out from the fight records on each fighter’s <a href="https://en.wikipedia.org/wiki/List_of_current_UFC_fighters">Wikipedia</a> page, checked December 24, 2026. They cover UFC bouts only. The day counts update by themselves; new fights do not.</p>';

$('desk').addEventListener('submit',async e=>{e.preventDefault();const m=$('gatemsg'),code=$('code').value;m.textContent='Checking the code…';
 let d;try{d=await unlock(code)}catch{m.textContent='This browser can’t open the data. Use an up-to-date browser on the https address.';return}
 if(!d){m.textContent='That code doesn’t match. Check for missing characters and try again.';return}
 open=d;store.set(code);desk();$('desk').scrollIntoView()});

// ---- Report on each fighter's own page
const onProfile=f=>{if(!f)return;const raw=open?.[f.id]??SAMPLE[f.id],has=raw||!['pinas','szabova','saidov','jimenez','humphrey','sundell'].includes(f.id);if(!has)return;
 $('profile').querySelector('.corp')?.remove();
 $('profile').insertAdjacentHTML('beforeend',`<div class="pale corp"><div class="in block"><h2>Company report</h2>${raw?report(f.id,raw)+src:`<div class="locked"><p>Exposure, availability, fight style, reliability and markets for ${f.name}, with every UFC bout.</p><a class="btn" href="#companies">See how to unlock it</a></div>`}</div></div>`)};
let now=null;
addEventListener('view',e=>{now=e.detail.f;onProfile(now)});
desk();
const h=location.hash;if(h.startsWith('#fighter-'))onProfile(now=by[h.slice(9)]);
const saved=store.get();if(saved)unlock(saved).then(d=>{if(d){open=d;desk();onProfile(now)}}).catch(()=>{});
}
