#ifndef ZAPLITE_WEB_DASHBOARD_H
#define ZAPLITE_WEB_DASHBOARD_H

// Embedded single-file fallback served when LittleFS assets are not uploaded.
// Source files with separated HTML/CSS/JS live in esp32_code/data/.
static const char ZAPLITE_INDEX_HTML[] PROGMEM = R"rawliteral(
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Zaplite Smart Home</title>
  <style>
    body{margin:0;font-family:system-ui,sans-serif;background:#0f172a;color:#f1f5f9;padding:16px}
    .wrap{max-width:680px;margin:auto}.card{background:#1e293b;border:1px solid #334155;border-radius:12px;padding:14px;margin-bottom:12px}
    .grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(200px,1fr));gap:12px}
    .row{display:flex;gap:8px;margin-top:10px}input{flex:1;padding:8px;border-radius:8px;border:1px solid #334155;background:#0b1220;color:#fff}
    button{flex:1;border:0;border-radius:8px;padding:8px;font-weight:600;cursor:pointer;color:#fff;background:#475569}
    .on{background:#16a34a}.off{background:#dc2626}.apply{flex:0 0 auto;background:#38bdf8;color:#082f49}
    .meta{color:#94a3b8;font-size:.82rem;display:flex;gap:14px;flex-wrap:wrap;margin-top:12px}
  </style>
</head>
<body>
  <div class="wrap">
    <h1>Zaplite Smart Home</h1>
    <div class="card">
      <div class="row">
        <input id="k" type="password" placeholder="Enter X-API-Key" />
        <button class="apply" onclick="saveKey()">Apply</button>
      </div>
      <div id="msg" class="meta"></div>
    </div>
    <div id="grid" class="grid"></div>
    <div id="meta" class="meta">Connecting...</div>
  </div>
  <script>
    const kEl=document.getElementById('k'),msg=document.getElementById('msg'),grid=document.getElementById('grid'),meta=document.getElementById('meta');
    kEl.value=sessionStorage.getItem('zaplite_api_key')||'';
    function saveKey(){sessionStorage.setItem('zaplite_api_key',kEl.value.trim());msg.textContent='Key saved for session.';refresh();}
    async function cmd(id,act){
      const r=await fetch(`/relay/${id}/${act}`,{method:'POST',headers:{'X-API-Key':sessionStorage.getItem('zaplite_api_key')||''}});
      msg.textContent=r.status===401?'Unauthorized: invalid X-API-Key.':(r.ok?`CH ${id} ${act.toUpperCase()} OK`:`Error HTTP ${r.status}`);
      if(r.ok)refresh();
    }
    async function refresh(){
      try{
        const d=await(await fetch('/status')).json();
        meta.textContent=`IP: ${d.ip} | RSSI: ${d.rssi} dBm | Uptime: ${Math.floor((d.uptime_ms||0)/1000)}s`;
        grid.innerHTML=(d.channels||[]).map(c=>`<div class="card"><strong>${c.name} (CH ${c.id}) — ${c.state?'ON':'OFF'}</strong><div class="meta">GPIO ${c.pin}</div><div class="row"><button class="on" onclick="cmd(${c.id},'on')">ON</button><button class="off" onclick="cmd(${c.id},'off')">OFF</button><button onclick="cmd(${c.id},'toggle')">Toggle</button></div></div>`).join('');
      }catch{meta.textContent='Offline';}
    }
    refresh();setInterval(refresh,3000);
  </script>
</body>
</html>
)rawliteral";

#endif // ZAPLITE_WEB_DASHBOARD_H
