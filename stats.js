// Statistics and charts shared by fighter pages, Compare and The Lab. Uses esc() from app.js.
// A fight is {res:'W|L|D|NC', how:'ko|sub|dec|other', secs, me, him}; me and him are the ten counts below, or null when nothing was recorded.
const COUNTS=['kd','sl','sa','tl','ta','sub','ctrl','head','body','leg'];
const howOf=m=>/KO/.test(m)?'ko':/ubmission/.test(m)?'sub':/decision/.test(m)?'dec':'other';
// One entry of a fighter page's list, written by build.ps1
const bout=([word,opp,oppSlug,method,event,eventSlug,day,cls,title,secs,end,me,him])=>({res:{Win:'W',Loss:'L',Draw:'D'}[word]??'NC',how:howOf(method??''),opp,oppSlug,method,event,eventSlug,day,cls,title,secs,end,me,him});
// Totals for any set of fights. Rates come only from fights with recorded statistics, exactly as data.ps1 works them out.
const agg=L=>{const t={fights:L.length,n:0,secs:0,cage:0,W:0,L:0,D:0,NC:0,ko:0,subw:0,dec:0,other:0,osl:0,osa:0,otl:0,ota:0};COUNTS.forEach(k=>t[k]=0);
 for(const f of L){t[f.res]++;t.cage+=f.secs;if(f.res==='W')t[{ko:'ko',sub:'subw',dec:'dec',other:'other'}[f.how]]++;
  if(f.me&&f.him){t.n++;t.secs+=f.secs;COUNTS.forEach((k,i)=>t[k]+=f.me[i]);t.osl+=f.him[1];t.osa+=f.him[2];t.otl+=f.him[3];t.ota+=f.him[4]}}
 const per=(a,b,x=1)=>b?a/b*x:null,min=t.secs/60;
 t.slpm=per(t.sl,min);t.sapm=per(t.osl,min);t.diff=min?t.slpm-t.sapm:null;t.acc=per(t.sl,t.sa,100);t.def=t.osa?100-100*t.osl/t.osa:null;t.kd15=per(t.kd,min,15);
 t.td15=per(t.tl,min,15);t.tdacc=per(t.tl,t.ta,100);t.tddef=t.ota?100-100*t.otl/t.ota:null;t.sub15=per(t.sub,min,15);t.ctrlpct=per(t.ctrl,t.secs,100);
 t.fin=t.ko+t.subw;t.finpct=per(t.fin,t.W,100);t.kopct=per(t.ko,t.W,100);t.subpct=per(t.subw,t.W,100);t.winpct=per(t.W,t.fights,100);t.avg=per(t.cage/60,t.fights);t.hours=t.cage/3600;
 return t};
const fmt=(v,d=0,u='')=>v==null||Number.isNaN(v)?'n/a':v.toLocaleString('en-US',{minimumFractionDigits:d,maximumFractionDigits:d})+u;
const shortDay=d=>new Date(d+'T12:00').toLocaleDateString('en-US',{month:'short',day:'numeric',year:'numeric'});

// ---- Charts: plain SVG drawn at the size of its box, redrawn when the box changes.
// draw(width) returns {h, body, stops:[{x, title, rows:[[value,label,class]]}], label}. Pointer, touch and arrow keys all move through the stops.
const chart=(el,draw)=>{let last=0,at=-1;
 const paint=()=>{const w=Math.floor(el.clientWidth);if(!w)return;last=w;at=-1;const d=draw(w);
  if(!d){el.innerHTML='<p class="empty">Nothing recorded for these years.</p>';return}
  el.innerHTML=`<svg width="${w}" height="${d.h}" viewBox="0 0 ${w} ${d.h}" role="img" tabindex="0" aria-label="${esc(d.label)} Use the arrow keys to read each point.">${d.body}<line class="cross" y1="8" y2="${d.h-24}" visibility="hidden"/></svg><div class="tip" role="status" hidden></div>`;
  const svg=el.firstChild,tip=el.lastChild,cross=svg.lastChild;
  const show=i=>{at=i;const s=d.stops[i];if(!s)return hide();cross.setAttribute('x1',s.x);cross.setAttribute('x2',s.x);cross.setAttribute('visibility','visible');
   tip.replaceChildren();const h=document.createElement('p');h.textContent=s.title;tip.append(h);
   s.rows.forEach(([v,l,c])=>{const r=document.createElement('div'),k=document.createElement('i'),b=document.createElement('b'),t=document.createElement('span');k.className=c??'';b.textContent=v;t.textContent=l;r.append(k,b,t);tip.append(r)});
   tip.hidden=false;const half=tip.offsetWidth/2;tip.style.left=Math.max(half,Math.min(w-half,s.x))+'px'};
  const hide=()=>{at=-1;tip.hidden=true;cross.setAttribute('visibility','hidden')};
  const near=e=>{const x=e.clientX-svg.getBoundingClientRect().left;let b=0;d.stops.forEach((s,i)=>{if(Math.abs(s.x-x)<Math.abs(d.stops[b].x-x))b=i});if(b!==at)show(b)};
  svg.addEventListener('pointermove',near);svg.addEventListener('pointerdown',near);svg.addEventListener('pointerleave',hide);svg.addEventListener('blur',hide);
  svg.addEventListener('keydown',e=>{const k={ArrowRight:1,ArrowLeft:-1}[e.key];if(k){e.preventDefault();show(at<0?(k>0?0:d.stops.length-1):Math.max(0,Math.min(d.stops.length-1,at+k)))}else if(e.key==='Escape')hide()})};
 paint();if(!el.watch)(el.watch=new ResizeObserver(()=>{if(Math.floor(el.clientWidth)!==last)el.paint()})).observe(el);el.paint=paint};
const steps=(max,n=4)=>{if(!(max>0))return [0,1];const raw=max/n,p=10**Math.floor(Math.log10(raw)),s=[1,2,5,10].find(k=>k*p>=raw)*p,out=[];for(let v=0;v<max+s*.999;v+=s)out.push(+v.toFixed(6));return out};
const column=(x,y,w,h,c,up=true)=>{if(h<=0)return '';const r=Math.min(4,h,w/2);return `<path class="${c}" d="${up?`M${x} ${y+h}V${y+r}q0 ${-r} ${r} ${-r}h${w-2*r}q${r} 0 ${r} ${r}V${y+h}z`:`M${x} ${y}V${y+h-r}q0 ${r} ${r} ${r}h${w-2*r}q${r} 0 ${r} ${-r}V${y}z`}"/>`};
const thin=(n,w,each=46)=>Math.max(1,Math.ceil(n*each/w));
// Columns. items: [{x label, up:[[value,class],…], down, title, rows}]. "up" stacks; "down" hangs below the zero line on the same scale.
const columns=(el,{items,label,digits=0,h=230})=>chart(el,w=>{if(!items.length)return null;const L=40,B=24,T=10,iw=w-L-6,sum=i=>i.up.reduce((a,[v])=>a+v,0);
 const hi=Math.max(...items.map(sum)),lo=Math.max(0,...items.map(i=>i.down??0)),t=steps(Math.max(hi,lo)||1,lo?3:4),step=t[1],top=Math.ceil(hi/step-1e-9)*step||step,bot=lo?Math.ceil(lo/step-1e-9)*step:0,k=(h-T-B)/(top+bot),zero=T+top*k,band=iw/items.length,bw=Math.max(2,Math.min(24,band-3)),every=thin(items.length,iw);
 let body='';for(let v=-bot;v<=top+1e-9;v+=step)body+=`<line class="${Math.abs(v)<1e-9?'axis':'grid'}" x1="${L}" x2="${w-6}" y1="${zero-v*k}" y2="${zero-v*k}"/><text x="${L-8}" y="${zero-v*k+4}" text-anchor="end">${fmt(Math.abs(v),step<1?1:0)}</text>`;
 const stops=items.map((it,i)=>{const x=L+band*(i+.5);let y=zero;it.up.forEach(([v,c],j)=>{const hh=v*k;y-=hh;body+=j===it.up.length-1||it.up.slice(j+1).every(z=>!z[0])?column(x-bw/2,y,bw,Math.max(0,hh-(j?2:0)),c):`<rect class="${c}" x="${x-bw/2}" y="${y}" width="${bw}" height="${Math.max(0,hh-(j?2:0))}"/>`});
  if(it.down)body+=column(x-bw/2,zero+1,bw,it.down*k,'c2',false);if(i%every===0)body+=`<text x="${x}" y="${h-6}" text-anchor="middle">${esc(it.x)}</text>`;return {x,title:it.title,rows:it.rows}});
 return {h,body,stops,label}});
// Lines. series: [{name, cls, pts:[{x, y, title, rows}], step}]. A null y breaks the line. "flip" puts low values at the top.
const lines=(el,{series,label,digits=0,flip=false,ticks,ref,time=false,h=240,unit=''})=>chart(el,w=>{const all=series.flatMap(s=>s.pts).filter(p=>p.y!=null);if(!all.length)return null;const L=44,B=24,T=12,Rr=12,iw=w-L-Rr;
 const xs=all.map(p=>p.x),x0=Math.min(...xs),x1=Math.max(...xs),ys=all.map(p=>p.y).concat(ref?ref.v:[]),neg=Math.min(0,...ys),t=ticks??(neg<0?(()=>{const s=steps(Math.max(...ys.map(Math.abs)))[1],o=[];for(let v=Math.floor(neg/s)*s;v<=Math.max(...ys)+s*.999;v+=s)o.push(+v.toFixed(6));return o})():steps(Math.max(...ys)));
 const a=t[0],b=t.at(-1),X=v=>L+(x1===x0?iw/2:(v-x0)/(x1-x0)*iw),Y=v=>flip?T+(v-a)/(b-a)*(h-T-B):h-B-(v-a)/(b-a)*(h-T-B);
 let body=t.map(v=>`<line class="grid" x1="${L}" x2="${w-Rr}" y1="${Y(v)}" y2="${Y(v)}"/><text x="${L-8}" y="${Y(v)+4}" text-anchor="end">${flip&&v===0?'C':fmt(v,Number.isInteger(t[1])?0:1)}</text>`).join('');
 if(time){const y0=new Date(x0).getFullYear(),y1=new Date(x1).getFullYear(),ev=thin(y1-y0+1,iw,42);for(let y=y0;y<=y1;y++){const x=X(+new Date(y,0,1));if((y-y0)%ev===0&&x>=L-2)body+=`<text x="${Math.min(x,w-16)}" y="${h-6}" text-anchor="middle">${y}</text>`}if(y0===y1||X(+new Date(y1,0,1))-L<0)body+=`<text x="${L}" y="${h-6}">${y0}</text>`}
 if(ref)body+=`<line class="ref" x1="${L}" x2="${w-Rr}" y1="${Y(ref.v)}" y2="${Y(ref.v)}"/>`;
 const by=new Map;series.forEach(s=>{let d='',pen=false;const dots=[];s.pts.forEach(p=>{if(p.y==null){pen=false;return}const x=X(p.x),y=Y(p.y);d+=!pen?`M${x} ${y}`:s.step?`H${x}V${y}`:`L${x} ${y}`;pen=true;dots.push([x,y]);const k=Math.round(x);if(!by.has(k))by.set(k,{x,title:p.title,rows:[]});by.get(k).rows.push(...p.rows)});
  body+=`<path class="ln ${s.cls}" d="${d}"/>`+(dots.length<=iw/14?dots:[dots.at(-1)]).map(([x,y])=>`<circle class="${s.cls}" cx="${x}" cy="${y}" r="4"/>`).join('')});
 if(ref)body+=`<text class="reft" x="${w-Rr}" y="${Y(ref.v)-6}" text-anchor="end">${esc(ref.name)} ${fmt(ref.v,digits,unit)}</text>`;
 return {h,body,stops:[...by.values()].sort((p,q)=>p.x-q.x),label}});
// One whole split into named parts
const split=(el,parts)=>{const sum=parts.reduce((a,p)=>a+p[1],0);el.innerHTML=sum?`<div class="split" role="img" aria-label="${parts.map(p=>`${p[0]} ${p[1]}`).join(', ')}">${parts.map((p,i)=>p[1]?`<i class="c${i+1}" style="flex-grow:${p[1]}" title="${p[0]}: ${p[1]}"></i>`:'').join('')}</div><ul class="key">${parts.map((p,i)=>`<li><i class="c${i+1}"></i>${p[0]} <b>${fmt(p[1])}</b> <span class="dim">${Math.round(100*p[1]/sum)}%</span></li>`).join('')}</ul>`:'<p class="empty">None recorded for these years.</p>'};
// Ranking positions over time. people: [{name, cls, ranks:[[day, division, position],…]}]
const rankChart=(el,people,divs)=>{const place=p=>p===0?'Champion':p===.5?'Interim champion':'No. '+p,series=[];
 people.forEach(f=>{const by={};f.ranks.forEach(([d,i,p])=>(by[i]??=[]).push([d,p]));Object.entries(by).forEach(([i,L])=>{const pts=[];L.forEach(([d,p],n)=>{const x=+new Date(d+'T12:00');if(n&&x-pts.at(-1).x>100*864e5)pts.push({x,y:null});pts.push({x,y:p,title:shortDay(d),rows:[[place(p),people.length>1?`${f.name}, ${divs[i].toLowerCase()}`:divs[i],f.cls]]})});series.push({cls:f.cls,pts,step:true})})});
 lines(el,{series,flip:true,time:true,ticks:[0,5,10,15],label:`Ranking over time for ${people.map(f=>f.name).join(' and ')}. C is champion.`})};
