// Checks the browser's arithmetic against the builder's: node check.js, after build.ps1.
// 1. agg() in stats.js must give the same career figures build.ps1 printed on every fighter page.
// 2. Every outline drawing a page uses must exist, and must match the height, reach and stance on that page.
// 3. The Lab's data must give every fighter the same totals as their own page.
const fs=require('fs'),vm=require('vm'),assert=require('assert'),S=__dirname+'/_site/';
const {agg,bout,fmt}=vm.runInNewContext(fs.readFileSync(__dirname+'/stats.js','utf8')+';({agg,bout,fmt})',{});
const own={},bad=[];let figures=0,drawings=0;
for(const file of fs.readdirSync(S+'fighters')){const h=fs.readFileSync(S+'fighters/'+file,'utf8'),m=/<script type="application\/json" id="data">(.*?)<\/script>/s.exec(h);if(!m){bad.push(file+': no data');continue}
 const d=JSON.parse(m[1]),t=agg(d.fights.map(bout));own[d.slug]=t;
 const g=/^figures\/([mw])-(\d+)-(\d+)-(\d+)-([osn])\.svg$/.exec(d.thumb||'');if(g){drawings++;const ft=/^(\d+)' ?(\d+)/.exec(d.h||'');
  if(!fs.existsSync(S+d.thumb)||/NaN|Infinity/.test(fs.readFileSync(S+d.thumb,'utf8'))||!h.includes(`src='../${d.thumb}'`)||ft&&+g[2]!==ft[1]*12+ +ft[2]||d.reach&&Math.abs(g[3]-parseFloat(d.reach))>.5||g[5]!==({Orthodox:'o',Southpaw:'s'}[d.stance]||'n'))bad.push(`${file}: drawing ${d.thumb} does not match ${d.h}, ${d.reach}, ${d.stance}`)}
 else if(!d.thumb&&!/class='ph mono'[^>]*>[^<]+</.test(h))bad.push(file+': no photo, drawing or initials');
 if(!d.ranks.every(r=>r.length===3))bad.push(file+': ranking history is not a flat list');
 const same=(k,shown,digits,unit)=>{figures++;const v=t[k];if(v==null?shown!=='n/a':Math.abs(parseFloat(shown.replace(/,/g,''))-v)>.5*10**-digits+1e-6)bad.push(`${file} ${k}: page ${shown}, script ${fmt(v,digits,unit)}`)};
 for(const [,k,n,u,v] of h.matchAll(/data-k='(\w+)' data-d='(\d)' data-u='(.*?)'>(.*?)</g))same(k,v,+n,u);
 for(const [,k,v] of h.matchAll(/data-m='(\w+)'><span>.*?<\/span><b>(.*?)<\/b>/g))same(k,v,0,'%');
 const w=/^(\d+)-(\d+)(?:-(\d+))?/.exec(d.ufc);if(w&&d.fights.length&&(+w[1]!==t.W||+w[2]!==t.L||+(w[3]??0)!==t.D))bad.push(`${file}: record ${d.ufc}, script ${t.W}-${t.L}-${t.D}`)}
const D=JSON.parse(fs.readFileSync(S+'data/lab.json')),F=D.f.map(()=>[]);
for(const [,,a,b,res,how,,secs,x,y] of D.b){const h=['ko','sub','dec','other'][how];F[a].push({res:['W','D','NC'][res],how:h,secs,me:x||null,him:y||null});F[b].push({res:['L','D','NC'][res],how:h,secs,me:y||null,him:x||null})}
D.f.forEach(([slug],i)=>{const t=agg(F[i]),o=own[slug];if(!o)return bad.push(slug+': in The Lab, no page');for(const k in o)if(o[k]!==t[k]&&!(Math.abs(o[k]-t[k])<1e-9))bad.push(`${slug} ${k}: page ${o[k]}, Lab ${t[k]}`)});
console.log(`${Object.keys(own).length} fighters, ${figures} printed figures, ${drawings} drawings, ${D.b.length} bouts, ${bad.length} differences`);
console.log(bad.slice(0,25).join('\n'));assert.equal(bad.length,0);
