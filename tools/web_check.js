// Opens a browser build, drives it and saves pictures. Needs Playwright with Chromium.
//   ROOT=build/web node tools/web_check.js <picture folder> <name> <width> <height> <pixel ratio> [1 for touch]
const {chromium}=require('playwright'); const http=require('http'),fs=require('fs'),path=require('path');
const [,,out,name,w,h,dpr,mob]=process.argv; const root=process.env.ROOT||'build/web';
const T={'.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.gz':'application/octet-stream','.png':'image/png'};
const srv=http.createServer((q,r)=>{const f=path.join(root,q.url.split('?')[0]==='/'?'index.html':q.url.split('?')[0]);if(!fs.existsSync(f)){r.writeHead(404);return r.end()}r.writeHead(200,{'Content-Type':T[path.extname(f)]||'application/octet-stream'});fs.createReadStream(f).pipe(r)}).listen(0,async()=>{
 const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
 const c=await b.newContext({viewport:{width:+w,height:+h},deviceScaleFactor:+dpr,hasTouch:!!+mob,isMobile:!!+mob});
 const p=await c.newPage(); p.on('console',m=>{const t=m.text(); if(!/GPU stall|GL Driver/.test(t))console.log(name,m.type(),t.slice(0,300))}); p.on('pageerror',e=>console.log(name,'PAGEERR',e.message));
 const t0=Date.now(); await p.goto('http://localhost:'+srv.address().port+'/?'+(process.env.CAR||''));
 await p.waitForSelector('#cover.ready',{timeout:80000}).catch(e=>console.log(name,'not ready')); console.log(name,'ready s',(Date.now()-t0)/1000);
 await p.screenshot({path:`${out}/${name}_0.png`});
 const W=+w,H=+h,s=ms=>p.waitForTimeout(ms);
 if(+mob){ await p.touchscreen.tap(W/2,H/2); await s(1500); const d=await c.newCDPSession(p);
  const tp=(type,pts)=>d.send('Input.dispatchTouchEvent',{type,touchPoints:pts.map(([x,y,id])=>({x,y,id}))});
  await tp('touchStart',[[W*.8,H*.75,1]]); await tp('touchMove',[[W*.8,H*.75-90,1]]); await s(300);
  await tp('touchStart',[[W*.8,H*.75-90,1],[W*.2,H*.75,2]]); await tp('touchMove',[[W*.8,H*.75-90,1],[W*.2+20,H*.75,2]]); await s(1800);
  await p.screenshot({path:`${out}/${name}_1.png`}); await tp('touchEnd',[]); await s(400);
  const port=H>W, k=port?W/540:H/540; const btn=(i)=>port?[(14+92*i+50)*k,170*k]:[W-(14+460-92*i-46)*k,38*k];
  await p.touchscreen.tap(...btn(2)); await s(300); await p.touchscreen.tap(...btn(2)); await s(2500); await p.screenshot({path:`${out}/${name}_2.png`});
  await p.touchscreen.tap(...btn(0)); await s(1200); await p.screenshot({path:`${out}/${name}_3.png`});
 } else { await p.mouse.click(W/2,H/2); await s(1000); await p.keyboard.down('w'); await s(2000); await p.screenshot({path:`${out}/${name}_1.png`}); await p.keyboard.up('w'); await p.keyboard.press('Tab'); await s(1000); await p.screenshot({path:`${out}/${name}_2.png`}); }
 await b.close(); srv.close(); });
