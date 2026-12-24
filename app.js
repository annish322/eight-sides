{
const $=i=>document.getElementById(i);
const by=Object.fromEntries(FIGHTERS.map(f=>[f.id,f]));
const champs=FIGHTERS.filter(f=>f.title), news=FIGHTERS.filter(f=>f.isNew);
const women=d=>d.startsWith('Women');
const nameOf=x=>by[x]?.name??x;
const last=x=>['zhang','Wang Cong'].includes(x)?nameOf(x).split(' ')[0]:nameOf(x).split(' ').slice(x==='saint-denis'?-2:-1).join(' ');
const linkTo=x=>by[x]?`<a href="#fighter-${x}">${by[x].name}</a>`:x;
const day=s=>{const [y,m,d]=s.split('-');return new Date(y,m-1,d)};
const fmt=s=>day(s).toLocaleDateString('en-US',{month:'short',day:'numeric'});
const today=new Date();today.setHours(0,0,0,0);
const ahead=s=>day(s)>=today;
const age=s=>{const b=day(s);return today.getFullYear()-b.getFullYear()-(today<new Date(today.getFullYear(),b.getMonth(),b.getDate())?1:0)};
const pic=(f,extra='')=>`<div class="pic">${f.photo===false?`<div class="none"><b aria-hidden="true">${f.name.split(' ').map(n=>n[0]).join('')}</b>No free-to-use photo yet</div>`:`<img src="photos/${f.id}.jpg" alt="${f.name}" width="400" height="500" loading="lazy">`}${extra}</div>`;
const tile=f=>`<a class="f" href="#fighter-${f.id}">${pic(f,f.title?'<span class="belt" style="color:inherit">Champion</span>':'')}<h3>${f.name}</h3><span>${f.div}${f.rec?`<br>${f.rec}`:''}</span></a>`;
const defs=n=>n===1?'defense':'defenses';

// Champions
const champRow=f=>`<article class="champ"><a href="#fighter-${f.id}" tabindex="-1" aria-hidden="true">${pic(f)}</a><div><div class="lb">${f.div}, ${DIVISIONS[f.div]} lb</div><h3><a href="#fighter-${f.id}">${f.name}</a></h3><p>${f.title[1]}. Champion since ${f.title[0]}.</p></div><div class="def"><b>${f.title[2]}</b>${defs(f.title[2])}</div></article>`;
$('men').innerHTML=champs.filter(f=>!women(f.div)).map(champRow).join('');
$('wom').innerHTML=champs.filter(f=>women(f.div)).map(champRow).join('');

// Highlights: one player that loops the chosen moment, like a gif
let moment=0,yt=null,ready=false,paused=matchMedia('(prefers-reduced-motion:reduce)').matches,loud=false,broken=false;
const face=x=>by[x]&&by[x].photo!==false?`<img src="photos/${x}.jpg" alt="" loading="lazy">`:'';
$('moments').innerHTML=HIGHLIGHTS.map((m,i)=>`<button type="button" data-i="${i}">${face(m[1])}<span><b>${m[0]}</b>${m[3]}</span></button>`).join('');
const watchUrl=m=>`https://www.youtube.com/watch?v=${m[4]}&t=${m[5]}s`;
const atHome=()=>!document.querySelector('[data-view=home]').hidden&&!document.hidden;
const labels=()=>{$('play').textContent=paused?'Play':'Pause';$('sound').textContent=loud?'Sound off':'Sound on'};
const mended=()=>{broken=false;$('play').hidden=$('sound').hidden=false;$('screen').classList.remove('still');$('screen').querySelector('.poster')?.remove()};
const fallback=()=>{mended();broken=true;$('play').hidden=$('sound').hidden=true;$('screen').classList.add('still');const m=HIGHLIGHTS[moment];
 $('screen').insertAdjacentHTML('beforeend',`<div class="poster">${face(m[1])}<div><p>This clip can’t play here.</p><a class="btn" href="${watchUrl(m)}" target="_blank" rel="noopener">Watch it on YouTube</a></div></div>`)};
const cue=()=>{const m=HIGHLIGHTS[moment],o={videoId:m[4],startSeconds:m[5]};if(paused||!atHome())yt.cueVideoById(o);else yt.loadVideoById(o)};
const show=i=>{moment=i;const m=HIGHLIGHTS[i];
 $('cap').innerHTML=`<p>${m[7]}</p><p>${linkTo(m[1])} and ${linkTo(m[2])}. <a href="${watchUrl(m)}" target="_blank" rel="noopener">Watch the UFC’s full video</a></p>`;
 document.querySelectorAll('#moments button').forEach((b,k)=>{b.classList.toggle('on',k===i);b.setAttribute('aria-pressed',k===i)});
 if(ready){mended();cue()}else if(broken)fallback()};
$('moments').addEventListener('click',e=>{const b=e.target.closest('button');if(b){paused=false;labels();show(+b.dataset.i)}});
$('play').addEventListener('click',()=>{paused=!paused;labels();if(ready)paused?yt.pauseVideo():yt.playVideo()});
$('sound').addEventListener('click',()=>{loud=!loud;labels();if(ready)loud?yt.unMute():yt.mute()});
const sync=()=>{if(ready&&!broken){if(atHome()&&!paused)yt.playVideo();else yt.pauseVideo()}};
document.addEventListener('visibilitychange',sync);
window.onYouTubeIframeAPIReady=()=>{yt=new YT.Player('player',{host:'https://www.youtube-nocookie.com',videoId:HIGHLIGHTS[moment][4],
 playerVars:{mute:1,controls:0,playsinline:1,rel:0,start:HIGHLIGHTS[moment][5]},
 events:{onReady(){ready=true;mended();yt.getIframe().title='UFC highlight video';yt.mute();cue()},onError:fallback}})};
setInterval(()=>{if(!ready||broken||paused||!atHome())return;const m=HIGHLIGHTS[moment],t=yt.getCurrentTime?.()??0;if(t>=m[6])yt.seekTo(m[5],true)},200);
const loadPlayer=()=>{if($('yt'))return;const s=document.createElement('script');s.id='yt';s.src='https://www.youtube.com/iframe_api';s.onerror=fallback;document.head.append(s);setTimeout(()=>{if(!ready&&!broken)fallback()},12000)};

// Events
const evRow=([d,a,b,card,place,title])=>`<article class="ev"><time datetime="${d}">${fmt(d)}</time><div><h3>${a?`${last(a)} vs. ${last(b)}`:'Main event to be announced'}</h3><div>${card}${title?`, ${title.toLowerCase()}`:''}. ${place}</div>${a?`<div>${linkTo(a)} and ${linkTo(b)}</div>`:''}</div>${a?`<div class="duo">${pic(by[a])}${pic(by[b])}</div>`:''}</article>`;
const soon=EVENTS.filter(e=>ahead(e[0]));
const over='<p>The listed events have passed. See <a href="https://www.ufc.com/events">UFC.com</a> for the latest schedule.</p>';
$('evs').innerHTML=soon.map(evRow).join('')||over;
$('next').innerHTML=(soon[0]?evRow(soon[0]):over)+'<p style="margin-top:22px"><a class="btn plain" href="#events">See all events</a></p>';
$('res').innerHTML=RESULTS.map(([a,b,verb,how,where])=>`<article><div class="duo">${pic(by[a])}${pic(by[b]||{name:b,photo:false})}</div><h3>${last(a)} ${verb} ${last(b)}</h3><div>${how}</div><div>${where}</div></article>`).join('');

// New fighters
const nextLine=f=>f.next&&ahead(f.next[2])?`Next: ${linkTo(f.next[0])}, ${f.next[1]}, ${fmt(f.next[2])}`:'';
$('newbies').innerHTML=news.map(f=>`<article class="new"><a href="#fighter-${f.id}" tabindex="-1" aria-hidden="true">${pic(f)}</a><div><span class="tag">${f.route}</span><h3><a href="#fighter-${f.id}">${f.name}</a></h3><div>${[f.div,f.from,f.rec&&`${f.rec} record`].filter(Boolean).join(', ')}</div><h4>Why they’re in the UFC</h4><p>${f.how}</p><h4>What’s happened since</h4><p>${f.why}</p>${nextLine(f)?`<p class="nextup">${nextLine(f)}</p>`:''}</div></article>`).join('');
$('home-new').innerHTML=['steveson','zaynukov','pinas','szabova','sundell'].map(i=>tile(by[i])).join('');
$('cls').innerHTML=CLASS_2026.map(([d,n])=>`<dt>${d}</dt><dd>${n}</dd>`).join('');

// Fighter list with search and filters
$('dv').insertAdjacentHTML('beforeend',Object.keys(DIVISIONS).map(d=>`<option>${d}</option>`).join(''));
const plain=s=>s.normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase();
const filter=()=>{const q=plain($('q').value.trim()),d=$('dv').value,k=$('kind').value;
 const hit=FIGHTERS.filter(f=>(!q||plain(f.name+' '+(f.from||'')).includes(q))&&(!d||f.div===d)&&(!k||(k==='champ'?f.title:f.isNew)));
 $('count').textContent=hit.length?`${hit.length} fighter${hit.length>1?'s':''}`:'No fighters match. Try a shorter name or choose all divisions.';
 $('list').innerHTML=hit.map(tile).join('')};
['q','dv','kind'].forEach(i=>$(i).addEventListener('input',filter));

// Profile page
const credit=id=>{const c=CREDITS.find(x=>x.slug===id);return c?`Photo: ${esc(c.by)}, ${c.licurl?`<a href="${esc(c.licurl)}">${esc(c.lic)}</a>`:esc(c.lic)}, via <a href="${esc(c.page)}">Wikimedia Commons</a>. Cropped.`:''};
const esc=s=>String(s).replace(/[&<>"']/g,c=>`&#${c.charCodeAt(0)};`);
const profile=f=>{const n=f.w&&Math.max(...f.w);
 const facts=[['Division',`${f.div}, ${DIVISIONS[f.div]} lb`],['From',f.from],['Age',f.born&&age(f.born)],['Height',f.ht],['Reach',f.reach],['Trains',f.gym]].filter(x=>x[1]);
 $('profile').innerHTML=`<div class="band"><div class="in prof" style="padding-top:36px"><div>${pic(f)}</div><div>${f.title?`<div class="lb" style="color:inherit">${f.div} champion</div>`:f.isNew?'<div class="lb" style="color:inherit">New fighter</div>':''}<h1 tabindex="-1">${f.name}</h1>${f.rec?`<div class="rec">${f.rec.split(',')[0]}</div>Professional record: wins, losses${/^\d+-\d+-\d/.test(f.rec)?', draws':''}${f.rec.includes(',')?'. Plus'+f.rec.split(',')[1]:''}`:''}</div></div></div>
 <div class="in body block"><div><h2>Facts</h2><dl class="facts">${facts.map(([a,b])=>`<dt>${a}</dt><dd>${b}</dd>`).join('')}</dl>
 ${f.w?`<h2>How they win</h2>${['Knockout','Submission','Decision'].map((l,i)=>`<div class="win">${l}, ${f.w[i]}<div style="width:${f.w[i]/n*100}%"></div></div>`).join('')}${f.dq?'<p style="margin-top:10px">Plus one win by disqualification.</p>':''}`:''}<p class="note">${credit(f.id)}</p></div>
 <div><h2>How they got to the UFC</h2><p>${f.how}</p><h2>Why they matter now</h2><p>${f.why}</p>${f.title?`<h2>The title</h2><p>${f.title[1]}. Champion since ${f.title[0]}, with ${f.title[2]||'no'} ${defs(f.title[2])} so far.</p>`:''}
 ${nextLine(f)?`<h2>Next fight</h2><p>${nextLine(f).replace('Next: ','Against ')}</p>`:''}
 <h2>Recent fights</h2><table class="last"><thead><tr><th>Result</th><th>Opponent</th><th>Method</th><th>Event</th></tr></thead><tbody>${f.last.map(r=>{const o=FIGHTERS.find(x=>x.name===r[1]);return `<tr><td>${r[0]}</td><td>${o?linkTo(o.id):r[1]}</td><td>${r[2]}</td><td>${r[3]}, ${r[4]}</td></tr>`}).join('')}</tbody></table>
 <p style="margin-top:28px"><a class="btn plain" href="#${f.isNew?'new-fighters':'fighters'}">${f.isNew?'All new fighters':'All fighters'}</a></p></div></div>`};

// History, glossary, credits
$('hist').innerHTML=HISTORY.map(h=>`<div><strong>${h[0]}</strong><p>${h[1]}</p></div>`).join('');
$('terms').innerHTML=TERMS.map(t=>`<div><dt>${t[0]}</dt><dd>${t[1]}</dd></div>`).join('');
const bars=(id,d)=>$(id).insertAdjacentHTML('beforeend',d.map(([n,v])=>`<div class="bar">${n}<div style="width:${v/d[0][1]*100}%">${v}</div></div>`).join(''));
bars('wins',[['Jon Jones',16],['Georges St-Pierre',13],['Demetrious Johnson',12],['Anderson Silva',11],['Amanda Nunes',11]]);
bars('defs',[['Demetrious Johnson, flyweight',11],['Anderson Silva, middleweight',10],['Georges St-Pierre, welterweight',9],['Jon Jones, light heavyweight',8]]);
$('cred').innerHTML=CREDITS.filter(c=>by[c.slug]).map(c=>`<li><b>${by[c.slug].name}.</b> ${credit(c.slug)}</li>`).join('');

// Scorecard: each round is null or [first, second]
let sc=[null,null,null,null,null];
const opts=[[10,8],[10,9],[9,10],[8,10]];
$('card').innerHTML='<div class="t r"><small>First fighter</small><span id="tr">0</span></div><div class="t b"><small>Second fighter</small><span id="tb">0</span></div>'+
 sc.map((_,r)=>`<div class="rd"><b>Round ${r+1}</b>${opts.map((o,k)=>`<button type="button" class="${k<2?'r':'b'}" data-r="${r}" data-k="${k}" aria-label="Round ${r+1}, ${k<2?'first':'second'} fighter wins 10 to ${Math.min(...o)}">${o.join('–')}</button>`).join('')}</div>`).join('')+
 '<div class="verdict"><span id="say" aria-live="polite"></span><button type="button" class="btn" id="clear">Clear card</button></div>';
const draw=()=>{const t=[0,1].map(j=>sc.reduce((a,s)=>a+(s?s[j]:0),0)),n=sc.filter(Boolean).length;
 $('tr').textContent=t[0];$('tb').textContent=t[1];
 $('say').textContent=!n?'Pick a score for round 1 to start.':`After ${n} scored round${n>1?'s':''}: ${t[0]===t[1]?'even':`${t[0]>t[1]?'first':'second'} fighter leads by ${Math.abs(t[0]-t[1])}`}.`;
 document.querySelectorAll('.rd button').forEach(b=>{const on=sc[b.dataset.r]?.join()===opts[b.dataset.k].join();b.classList.toggle('on',on);b.setAttribute('aria-pressed',on)})};
$('card').addEventListener('click',e=>{const b=e.target.closest('button');if(!b)return;
 if(b.id==='clear')sc=sc.map(()=>null);else{const o=opts[b.dataset.k],r=b.dataset.r;sc[r]=sc[r]?.join()===o.join()?null:o}
 draw()});

// Sections: the address decides which one shows
const views=[...document.querySelectorAll('[data-view]')];
const route=moved=>{const h=location.hash.slice(1),f=h.startsWith('fighter-')&&by[h.slice(8)];
 const v=f?'profile':views.some(x=>x.dataset.view===h&&h!=='profile')?h:'home';
 if(f)profile(f);
 views.forEach(x=>x.hidden=x.dataset.view!==v);
 const tab=f?(f.isNew?'new-fighters':'fighters'):v;
 document.querySelectorAll('nav a').forEach(a=>a.hash==='#'+tab?a.setAttribute('aria-current','page'):a.removeAttribute('aria-current'));
 if(v==='home')loadPlayer();sync();dispatchEvent(new CustomEvent('view',{detail:{f}}));
 if(moved){scrollTo(0,0);views.find(x=>!x.hidden).querySelector('h1').focus({preventScroll:true})}};
addEventListener('hashchange',()=>route(true));

const start=d=>{if(d){if(Array.isArray(d.sc)&&d.sc.length===5)sc=d.sc;if(HIGHLIGHTS[d.moment])moment=d.moment;['q','dv','kind'].forEach(i=>{if(typeof d[i]==='string')$(i).value=d[i]})}
 show(moment);filter();draw()};
labels();start();route(false);
const hot=window.claude?.hot;
hot?.snapshot?.(()=>({sc,moment,q:$('q').value,dv:$('dv').value,kind:$('kind').value}));
if(hot?.ready)hot.ready(d=>d&&start(d));else if(hot?.data)start(hot.data);
}
