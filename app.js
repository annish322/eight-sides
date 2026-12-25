// Behaviour for every page. Pages work without it, apart from search, Compare, The Lab and the company reports.
const $=i=>document.getElementById(i),$$=(s,r=document)=>[...r.querySelectorAll(s)];
const esc=s=>String(s).replace(/[&<>"']/g,c=>`&#${c.charCodeAt(0)};`);
const fold=s=>s.normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase().replace(/[łøđı]/g,c=>({ł:'l',ø:'o',đ:'d',ı:'i'}[c]));

// Motion. Only opacity, transform and line drawing move, each plays once, and nothing moves for visitors who ask for reduced motion.
const calm=matchMedia('(prefers-reduced-motion:reduce)');
const move=(el,frames,o)=>calm.matches?null:el.animate(frames,{duration:450,easing:'cubic-bezier(.2,.7,.2,1)',fill:'backwards',...o});
const settle=el=>move(el,{opacity:[0,1],transform:['translateY(6px)','none']},{duration:260});
const grow=(el,delay=0)=>$$('.lead i,.vs i,.trk i,.split i',el).forEach((b,i)=>move(b,{transform:['scaleX(0)','none']},{duration:650,delay:delay+Math.min(i*25,250)}));
const trace=el=>{$$('.plot .ln',el).forEach(p=>{const n=p.getTotalLength();move(p,{strokeDasharray:[`${n} ${n}`,`${n} ${n}`],strokeDashoffset:[n,0]},{duration:900})});$$('.plot circle',el).forEach(c=>move(c,{opacity:[0,1]},{delay:500}))};

// Menu on small screens
$('burger').addEventListener('click',e=>{const on=e.target.getAttribute('aria-expanded')!=='true';e.target.setAttribute('aria-expanded',on);e.target.textContent=on?'Close':'Menu';$('nav').classList.toggle('open',on)});
$('nav').addEventListener('click',e=>{if(e.target.closest('a')&&$('nav').classList.contains('open'))$('burger').click()});
addEventListener('keydown',e=>{if(e.key==='Escape'){if($('nav').classList.contains('open')){$('burger').click();$('burger').focus()}else document.activeElement?.blur?.()}});

// A photo that fails to load becomes initials
const mono=i=>{const s=document.createElement('span');s.className='ph mono';s.setAttribute('role','img');s.setAttribute('aria-label',i.alt+', photo unavailable');const w=i.alt.split(',')[0].split(/[\s-]+/);s.textContent=w[0][0]+(w.length>1?w.at(-1)[0]:'');i.replaceWith(s)};
document.addEventListener('error',e=>{if(e.target.matches?.('img.ph'))mono(e.target)},true);
document.addEventListener('load',e=>{if(e.target.matches?.('img.ph[loading=lazy]'))move(e.target,{opacity:[.2,1]},{duration:300})},true);
$$('img.ph').forEach(i=>{if(i.complete&&!i.naturalWidth&&i.src&&i.loading!=='lazy')mono(i)});

// Say so if the daily update has stopped
if(Date.now()-new Date($('stamp').dateTime)>4*864e5)$('stale').hidden=false;

// Rankings and history: the address picks the division
if($('filter')){const F=$('filter'),all=[...F.children],show=()=>{const h=location.hash.slice(1),champ=h==='champions',hit=all.filter(s=>s.id===h||s.dataset.g===h);
  const on=hit.length?hit:h===''&&F.dataset.first?[all[0]]:all;all.forEach(s=>s.hidden=!on.includes(s));F.classList.toggle('only',champ);
  const now=h||(F.dataset.first??'all');$$('.chips a').forEach(a=>a.hash==='#'+now?a.setAttribute('aria-current','true'):a.removeAttribute('aria-current'))};
 addEventListener('hashchange',()=>{show();scrollTo(0,0);settle(F)});show();if(location.hash)requestAnimationFrame(()=>scrollTo(0,0))}

// Directories: search, division, first letter, sorting
if($('dir')){const D=$('dir'),li=$$('li',D),what=$('n').textContent.split(' ').pop();let letter='';
 const draw=()=>{const q=fold($('q').value).split(/[^a-z0-9]+/).filter(Boolean),d=$('d')?.value??'';let n=0;
  li.forEach(x=>{x.classList.remove('wait');const on=q.every(w=>x.dataset.q.includes(w))&&(!d||x.dataset.d===d)&&(!letter||x.dataset.l===letter);x.hidden=!on;n+=on});
  $$('.yr',D).forEach(y=>y.hidden=!y.querySelector('li:not([hidden])'));
  $('n').textContent=n?`${n.toLocaleString('en-US')} ${n===1?what.slice(0,-1):what}`:`No ${what} match. Try fewer letters${$('d')?' or another division':''}.`};
 $('tools').addEventListener('submit',e=>e.preventDefault());$('q').addEventListener('input',draw);$('d')?.addEventListener('change',()=>{draw();settle(D)});
 const orig=[...li];$('s')?.addEventListener('change',e=>{const k=e.target.value,up=k==='r';D.append(...(k==='l'?orig:[...orig].sort((a,b)=>((+a.dataset[k]||0)-(+b.dataset[k]||0))*(up?1:-1))));li.forEach(x=>x.classList.remove('wait'));settle(D)});
 $('az')?.addEventListener('click',e=>{const l=e.target.dataset.l;if(!l)return;letter=letter===l?'':l;$$('button',$('az')).forEach(b=>b.setAttribute('aria-pressed',b.dataset.l===letter));draw();settle(D)});
 if($('q').value||$('d')?.value)draw()}

// Fighter search: a text field with a list of matches. ARIA combobox pattern.
const root=document.querySelector('link[href$="site.css"]').getAttribute('href').replace('site.css','');
const get=async p=>{const r=await fetch(root+p);if(!r.ok)throw Error(`${p}: ${r.status}`);return r.json()};
let index;const fighters=()=>index??=get('data/fighters.json').then(L=>L.map(([slug,name,div,rec,tag,pop])=>({slug,name,div,rec,tag,pop,key:fold(name)}))).catch(e=>{index=null;throw e});
const words=q=>fold(q).split(/[^a-z0-9]+/).filter(Boolean);
const match=(L,q)=>{const w=words(q);if(!w.length)return [];const at=f=>w.every(x=>f.key.split(/[^a-z0-9]+/).some(p=>p.startsWith(x)));
 return L.filter(f=>w.every(x=>f.key.includes(x))).sort((a,b)=>at(b)-at(a)||b.pop-a.pop||a.name.localeCompare(b.name))};
const picker=(input,choose)=>{const box=document.createElement('ul');box.className='menu';box.id=input.id+'-list';box.setAttribute('role','listbox');box.hidden=true;input.after(box);
 for(const [k,v] of Object.entries({role:'combobox','aria-autocomplete':'list','aria-expanded':'false','aria-controls':box.id,autocomplete:'off',spellcheck:'false'}))input.setAttribute(k,v);
 let hits=[],on=-1,turn=0;
 const shut=()=>{turn++;box.hidden=true;on=-1;input.setAttribute('aria-expanded','false');input.removeAttribute('aria-activedescendant')};
 const mark=n=>{on=n;[...box.children].forEach((x,i)=>x.setAttribute('aria-selected',i===n));n<0?input.removeAttribute('aria-activedescendant'):(input.setAttribute('aria-activedescendant',`${box.id}-${n}`),box.children[n].scrollIntoView({block:'nearest'}))};
 const take=f=>{input.value=f.name;shut();choose(f)};
 input.addEventListener('input',async()=>{const me=++turn;let L;try{L=await fighters()}catch{return}if(me!==turn)return;hits=match(L,input.value).slice(0,8);
  if(!words(input.value).length)return shut();
  box.innerHTML=hits.map((f,i)=>`<li role="option" id="${box.id}-${i}" aria-selected="false"><b>${esc(f.name)}</b><span>${esc([f.tag,f.div,f.rec].filter(Boolean).join(', '))}</span></li>`).join('')||'<li class="none">No fighter by that name</li>';box.hidden=false;on=-1;input.setAttribute('aria-expanded','true');input.removeAttribute('aria-activedescendant')});
 input.addEventListener('keydown',e=>{if(box.hidden)return;if(e.key==='ArrowDown'||e.key==='ArrowUp'){e.preventDefault();if(hits.length)mark((on+(e.key==='ArrowDown'?1:on<0?0:-1)+hits.length)%hits.length)}else if(e.key==='Enter'&&on>=0){e.preventDefault();take(hits[on])}else if(e.key==='Escape'){e.stopPropagation();shut()}});
 box.addEventListener('pointerdown',e=>{e.preventDefault()});box.addEventListener('click',e=>{const x=e.target.closest('[role=option]');if(x)take(hits[[...box.children].indexOf(x)])});
 input.addEventListener('blur',shut)};
$$('[data-find]').forEach(i=>picker(i,f=>{location.href=`${root}fighters/${f.slug}.html`}));

// Search results page
if($('found')){const q=(new URLSearchParams(location.search).get('q')??'').trim(),out=$('found');$('sq').value=q;
 if(q)Promise.all([fighters(),get('data/events.json')]).then(([F,E])=>{const f=match(F,q),w=words(q),e=w.length?E.map(([slug,name,day])=>({slug,name,day,key:fold(name)+' '+day})).filter(x=>w.every(k=>x.key.includes(k))):[];
  document.title=`${q}: search | Eight Sides`;
  const part=(t,L,row)=>L.length?`<h2>${t} <span class="dim">${L.length}</span></h2><ul class="names">${L.slice(0,60).map(row).join('')}</ul>${L.length>60?'<p class="dim mt">Showing the first 60. Add another word to narrow it down.</p>':''}`:'';
  out.innerHTML=part('Fighters',f,x=>`<li><a href="fighters/${x.slug}.html">${esc(x.name)}</a><span class="dim">${esc([x.tag,x.div,x.rec].filter(Boolean).join(', '))}</span></li>`)+part('Events',e,x=>`<li><a href="events/${x.slug}.html">${esc(x.name)}</a><span class="dim">${esc(x.day)}</span></li>`)||`<p>Nothing matches “${esc(q)}”. Try a last name, an event number or a city.</p>`;settle(out)}).catch(()=>{out.innerHTML='<p>The search data didn’t load. Check your connection and reload the page.</p>'})}

// Rankings on an earlier date
if($('when')){const S=$('when'),out=$('past'),now=$('filter');let H;
 const day=d=>new Date(d+'T12:00').toLocaleDateString('en-US',{month:'long',day:'numeric',year:'numeric'}),pos=p=>p===0?'C':p===.5?'IC':p;
 const draw=async()=>{const n=S.value;now.hidden=n!=='';out.hidden=n==='';$('today').hidden=n!=='';if(n==='')return;
  try{H??=await get('data/rank-history.json')}catch{out.innerHTML='<p>The ranking history didn’t load. Check your connection and try again.</p>';return}
  const s=H.snaps[n],prev=H.snaps[n-1],h=location.hash.slice(1),read=(x,d)=>{const a=x?.[2][d],r=[];if(a)for(let i=0;i<a.length;i+=2)r.push([a[i],a[i+1]]);return r};
  const show=H.divs.map((d,i)=>[d,i]).filter(([d])=>{const id=fold(d).replace(/[^a-z]+/g,'-').replace("women-s",'womens'),w=d.startsWith('Women');return !h||h==='all'||h==='champions'||id===h||(h==='women'&&w)||(h==='men'&&!w)});
  out.innerHTML=`<p>Rankings as of <b>${day(s[0])}</b>, ${s[1]?'from the Meta computer model':'voted by the media panel'}.${prev?` Movement is measured against ${day(prev[0])}.`:''}</p><div class="snap">`+show.map(([d,i])=>{const L=read(s,i).filter(x=>h!=='champions'||x[0]<1),old=new Map(read(prev,i).map(([p,f])=>[f,p]));if(!L.length)return '';
   return `<section><h2>${esc(d)}</h2><ol>${L.map(([p,f])=>{const [slug,name]=H.names[f],o=old.get(f),m=!prev||!old.size?'':o==null?'<span class="mv up">New entry</span>':p<1&&o>=1?'<span class="mv up">Won the title</span>':p>=1&&o<1?'<span class="mv down">Was champion</span>':o>p?`<span class="mv up">Up ${o-p}</span>`:o<p?`<span class="mv down">Down ${p-o}</span>`:'';
    return `<li><b class="no">${pos(p)}</b>${slug?`<a href="fighters/${slug}.html#ranking">${esc(name)}</a>`:`<span>${esc(name)}</span>`}${m}</li>`}).join('')}</ol></section>`}).join('')+'</div>';settle(out)};
 S.addEventListener('change',draw);addEventListener('hashchange',draw);draw()}
// Practice scorecard: each round is null or [first, second]
if($('card')){let sc=[null,null,null,null,null];const opts=[[10,8],[10,9],[9,10],[8,10]];
 $('card').innerHTML='<div class="t a"><small>First fighter</small><span id="tr">0</span></div><div class="t b"><small>Second fighter</small><span id="tb">0</span></div>'+
  sc.map((_,r)=>`<div class="rd"><b>Round ${r+1}</b>${opts.map((o,k)=>`<button type="button" class="${k<2?'a':'b'}" data-r="${r}" data-k="${k}" aria-label="Round ${r+1}, ${k<2?'first':'second'} fighter wins 10 to ${Math.min(...o)}">${o.join('–')}</button>`).join('')}</div>`).join('')+
  '<div class="verdict"><span id="say" aria-live="polite"></span><button type="button" class="btn" id="clear">Clear card</button></div>';
 const draw=()=>{const t=[0,1].map(j=>sc.reduce((a,s)=>a+(s?s[j]:0),0)),n=sc.filter(Boolean).length;['tr','tb'].forEach((id,j)=>{const e=$(id);if(e.textContent===String(t[j]))return;e.textContent=t[j];e.style.display='inline-block';move(e,{transform:['translateY(-6px)','none'],opacity:[.3,1]},{duration:240})});
  $('say').textContent=!n?'Pick a score for round 1 to start.':`After ${n} scored round${n>1?'s':''}: ${t[0]===t[1]?'even':`${t[0]>t[1]?'first':'second'} fighter leads by ${Math.abs(t[0]-t[1])}`}.`;
  $$('.rd button').forEach(b=>{const on=sc[b.dataset.r]?.join()===opts[b.dataset.k].join();b.classList.toggle('on',on);b.setAttribute('aria-pressed',on)})};
 $('card').addEventListener('click',e=>{const b=e.target.closest('button');if(!b)return;if(b.id==='clear')sc=sc.map(()=>null);else{const o=opts[b.dataset.k],r=b.dataset.r;sc[r]=sc[r]?.join()===o.join()?null:o}draw()});draw()}

// Cards below the first screen rise into place as they are reached. Only this script hides them, so they always show without it.
if(!calm.matches&&'IntersectionObserver' in window){
 const seen=new IntersectionObserver(L=>{let n=0;L.forEach(({target:el,isIntersecting:on,boundingClientRect:r})=>{
  if(!on){if(r.width&&r.top>innerHeight)el.classList.add('wait');return}
  seen.unobserve(el);if(!el.classList.contains('wait'))return;el.classList.remove('wait');if(r.bottom<0)return;
  const delay=Math.min(n++,6)*40;move(el,{opacity:[0,1],transform:['translateY(14px)','none']},{delay});grow(el,delay+120);trace(el)})},{rootMargin:'99999px 0px -40px 0px'});
 $$('.feature,.event,.face,.results>.box,.moves>.box,.marks>.box,.leads>.box,.belts>li,.dir>li,.pop>li,.holder,.conts>li,.bout,.stones>li,.timeline>li,#charts .box').forEach(x=>seen.observe(x))}
