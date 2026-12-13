
const { spawn } = require('child_process');
const fs = require('fs');
const [,, url, w, h, out, waitMs, clickX, clickY, scrollY] = process.argv;
const port = 9300 + Math.floor(Math.random()*500);
const prof = '/tmp/lg/cdp-' + port;
const ch = spawn('google-chrome', ['--headless=new','--no-sandbox','--hide-scrollbars','--remote-debugging-port='+port,'--user-data-dir='+prof,'--window-size='+w+','+h,'about:blank'], {stdio:'ignore'});
const sleep = ms => new Promise(r=>setTimeout(r,ms));
(async()=>{
  let ws;
  for (let i=0;i<50;i++){ try { const l = await (await fetch('http://127.0.0.1:'+port+'/json')).json(); const pg = l.find(x=>x.type==='page'); if (pg){ ws = new WebSocket(pg.webSocketDebuggerUrl); break;} } catch(e){} await sleep(200); }
  await new Promise(r=>ws.onopen=r);
  let id=0; const pend={}; const logs=[];
  ws.onmessage = e => { const m = JSON.parse(e.data); if (m.id && pend[m.id]) { pend[m.id](m); delete pend[m.id]; } if (m.method==='Runtime.consoleAPICalled') logs.push(m.params.args.map(a=>a.value).join(' ')); if (m.method==='Runtime.exceptionThrown') logs.push('EXC '+JSON.stringify(m.params.exceptionDetails.text)); };
  const send = (method, params={}) => new Promise(r=>{ const i=++id; pend[i]=r; ws.send(JSON.stringify({id:i,method,params})); });
  await send('Runtime.enable');
  const mobile = +w < 600;
  await send('Emulation.setDeviceMetricsOverride', {width:+w, height:+h, deviceScaleFactor: mobile?2:1, mobile});
  await send('Page.navigate', {url});
  await sleep(+waitMs||12000);
  if (clickX && +clickX) { for (const t of ['mousePressed','mouseReleased']) await send('Input.dispatchMouseEvent',{type:t,x:+clickX,y:+clickY,button:'left',clickCount:1}); await sleep(2500); }
  if (scrollY && +scrollY) { let left=+scrollY; while(left>0){ const d=Math.min(400,left); await send('Input.dispatchMouseEvent',{type:'mouseWheel',x:+w/2+ (+w>=900?120:0),y:+h/2,deltaX:0,deltaY:d}); left-=d; await sleep(120);} await sleep(1800); }
  const r = await send('Page.captureScreenshot', {format:'png'});
  fs.writeFileSync(out, Buffer.from(r.result.data,'base64'));
  console.log('saved', out, logs.filter(l=>/overflow|EXC|Error|error/i.test(l)).slice(0,10).join('\n'));
  ch.kill(); process.exit(0);
})().catch(e=>{console.error(e); ch.kill(); process.exit(1);});
