// 本站文件：先走网络（最多等 3 秒），没网或太慢时用缓存；CDN 库：先用缓存，后台更新
const C='hitway-v3';
const SHELL=['./','index.html','map.html','config.js','manifest.webmanifest','icon.svg','icon-192.png','icon-512.png'];
self.addEventListener('install',e=>{e.waitUntil(caches.open(C).then(c=>c.addAll(SHELL)).then(()=>self.skipWaiting()))});
self.addEventListener('activate',e=>{e.waitUntil(caches.keys().then(ks=>Promise.all(ks.filter(k=>k!==C).map(k=>caches.delete(k)))).then(()=>self.clients.claim()))});
const put=(r,res)=>{if(res&&res.ok){const cp=res.clone();caches.open(C).then(c=>c.put(r,cp))}return res};
self.addEventListener('fetch',e=>{const r=e.request;if(r.method!=='GET')return;const u=new URL(r.url);
  const cdn=/(cdn\.jsdelivr\.net|unpkg\.com|fonts\.(googleapis|gstatic)\.com)$/.test(u.hostname);
  if(cdn){e.respondWith(caches.match(r).then(hit=>{const net=fetch(r).then(res=>put(r,res));return hit||net}));return}
  if(u.origin!==location.origin)return;
  e.respondWith(new Promise(done=>{let sent=false;const send=x=>{if(!sent&&x){sent=true;done(x)}};
    const net=fetch(r).then(res=>put(r,res));
    const t=setTimeout(()=>caches.match(r,{ignoreSearch:true}).then(send),3000);
    net.then(res=>{clearTimeout(t);send(res)}).catch(()=>caches.match(r,{ignoreSearch:true}).then(x=>send(x||Response.error())));
  }))});
