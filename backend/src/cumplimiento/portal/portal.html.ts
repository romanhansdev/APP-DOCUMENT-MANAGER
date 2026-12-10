// Portal de fiscalización (Dictamen 789/15): siempre disponible, solo lectura, cada acceso auditado.
// Página autocontenida servida por la API; el script va aparte para usar una CSP estricta.
export const PORTAL_HTML = `<!doctype html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Portal de fiscalización · Document Manager</title>
<style>
  :root { --p:#4651B5; --ink:#1B1D2E; --mut:#6B6F86; --line:#E2E4EE; --bg:#F4F5FA; }
  * { box-sizing: border-box; }
  body { margin:0; font: 15px/1.5 -apple-system, "Segoe UI", Roboto, sans-serif; color:var(--ink); background:var(--bg); }
  header { background:var(--p); color:#fff; padding:18px 24px; display:flex; justify-content:space-between; align-items:center; }
  header h1 { font-size:18px; margin:0; font-weight:600; }
  main { max-width:1100px; margin:24px auto; padding:0 16px; }
  .card { background:#fff; border:1px solid var(--line); border-radius:16px; padding:20px; margin-bottom:16px; }
  label { display:block; font-size:13px; font-weight:600; margin:10px 0 4px; }
  input, select { width:100%; height:44px; border:1px solid var(--line); border-radius:12px; padding:0 12px; font:inherit; }
  button { height:44px; border:0; border-radius:12px; background:var(--p); color:#fff; font:inherit; font-weight:600; padding:0 18px; cursor:pointer; }
  button.sec { background:#fff; color:var(--p); border:1px solid var(--line); }
  .fila { display:grid; grid-template-columns: 2fr 1fr 1fr 1fr auto; gap:10px; align-items:end; }
  table { width:100%; border-collapse:collapse; font-size:14px; }
  th, td { text-align:left; padding:10px 8px; border-bottom:1px solid var(--line); vertical-align:top; }
  th { font-size:12px; color:var(--mut); text-transform:uppercase; letter-spacing:.04em; }
  code { font-size:11px; color:var(--mut); word-break:break-all; }
  .ok { color:#14794A; font-weight:600; } .mal { color:#B42318; font-weight:600; }
  .oculto { display:none; } .mut { color:var(--mut); font-size:13px; }
  @media print { header button, .noimp { display:none !important; } body { background:#fff; } .card { border:0; } }
</style>
</head>
<body>
<header><h1>Portal de fiscalización</h1><button id="salir" class="sec oculto" type="button">Salir</button></header>
<main>
  <section id="ingreso" class="card" style="max-width:420px; margin:40px auto">
    <p class="mut">Acceso de solo lectura para la Dirección del Trabajo. Cada ingreso y consulta queda registrado.</p>
    <form id="f-ingreso">
      <label for="rut">RUT del empleador</label><input id="rut" autocomplete="off" required>
      <label for="cred">Credencial</label><input id="cred" type="password" autocomplete="off" required>
      <p id="err" class="mal"></p>
      <button type="submit" style="width:100%">Ingresar</button>
    </form>
  </section>

  <section id="app" class="oculto">
    <div class="card noimp">
      <form id="f-buscar" class="fila">
        <div><label for="q">Trabajador (nombre o RUT) o folio</label><input id="q"></div>
        <div><label for="tipo">Tipo</label>
          <select id="tipo"><option value="">Todos</option><option value="entrega_epp">Entrega de EPP</option><option value="charla">Charla</option>
          <option value="consentimiento">Consentimiento</option><option value="papel_escaneado">Papel escaneado</option><option value="ratificacion">Ratificación</option></select></div>
        <div><label for="desde">Desde</label><input id="desde" type="date"></div>
        <div><label for="hasta">Hasta</label><input id="hasta" type="date"></div>
        <button type="submit">Buscar</button>
      </form>
    </div>
    <div class="card">
      <div style="display:flex; justify-content:space-between; align-items:center; gap:12px">
        <strong>Documentos firmados</strong>
        <span class="noimp"><button id="verificar" class="sec" type="button">Verificar cadena de auditoría</button>
        <button id="imprimir" class="sec" type="button">Imprimir</button></span>
      </div>
      <p id="cadena" class="mut"></p>
      <table><thead><tr><th>Fecha</th><th>Tipo</th><th>Folio</th><th>Trabajador</th><th>SHA-256</th><th class="noimp"></th></tr></thead><tbody id="docs"></tbody></table>
      <p class="noimp"><button id="mas" class="sec oculto" type="button">Cargar más</button></p>
    </div>
  </section>
</main>
<script src="portal.js"></script>
</body>
</html>`;

export const PORTAL_JS = `(() => {
  const $ = (id) => document.getElementById(id);
  let token = sessionStorage.getItem('dm_fisc') || '';
  let cursor = null;
  const TIPOS = { entrega_epp: 'Entrega de EPP', charla: 'Charla', consentimiento: 'Consentimiento', papel_para_firma: 'Papel para firma', papel_escaneado: 'Papel escaneado', ratificacion: 'Ratificación' };
  const api = async (ruta, opts = {}) => {
    const r = await fetch(ruta, { ...opts, headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: 'Bearer ' + token } : {}), ...(opts.headers || {}) } });
    if (r.status === 401) { salir(); throw new Error('Sesión vencida'); }
    if (!r.ok) throw new Error((await r.json().catch(() => ({}))).mensaje || 'Error');
    return r;
  };
  const txt = (s) => document.createTextNode(s == null ? '' : String(s));
  function mostrar(conectado) {
    $('ingreso').classList.toggle('oculto', conectado);
    $('app').classList.toggle('oculto', !conectado);
    $('salir').classList.toggle('oculto', !conectado);
  }
  function salir() { token = ''; sessionStorage.removeItem('dm_fisc'); mostrar(false); }
  async function abrir(id, sufijo) {
    const r = await api('documentos/' + id + (sufijo || ''));
    const url = URL.createObjectURL(await r.blob());
    window.open(url, '_blank', 'noopener');
  }
  async function buscar(reset) {
    if (reset) { cursor = null; $('docs').textContent = ''; }
    const p = new URLSearchParams();
    for (const k of ['q', 'tipo', 'desde', 'hasta']) if ($(k).value) p.set(k, $(k).value);
    if (cursor) p.set('cursor', cursor);
    const d = await (await api('documentos?' + p)).json();
    for (const doc of d.items) {
      const tr = document.createElement('tr');
      const celdas = [new Date(doc.creado_en).toLocaleString('es-CL'), TIPOS[doc.tipo] || doc.tipo, doc.folio,
        doc.trabajador_nombre ? doc.trabajador_nombre + ' · ' + doc.trabajador_rut : ''];
      for (const c of celdas) { const td = document.createElement('td'); td.appendChild(txt(c)); tr.appendChild(td); }
      const h = document.createElement('td'); const code = document.createElement('code'); code.appendChild(txt(doc.sha256)); h.appendChild(code); tr.appendChild(h);
      const acc = document.createElement('td'); acc.className = 'noimp';
      const b1 = document.createElement('button'); b1.type = 'button'; b1.className = 'sec'; b1.textContent = 'PDF'; b1.onclick = () => abrir(doc.id).catch((e) => alert(e.message));
      const b2 = document.createElement('button'); b2.type = 'button'; b2.className = 'sec'; b2.textContent = 'Certificado'; b2.onclick = () => abrir(doc.id, '/certificado').catch((e) => alert(e.message));
      acc.append(b1, ' ', b2); tr.appendChild(acc);
      $('docs').appendChild(tr);
    }
    cursor = d.siguienteCursor;
    $('mas').classList.toggle('oculto', !cursor);
  }
  $('f-ingreso').onsubmit = async (e) => {
    e.preventDefault(); $('err').textContent = '';
    try {
      const r = await api('fiscalizador/login', { method: 'POST', body: JSON.stringify({ rutEmpresa: $('rut').value, credencial: $('cred').value }) });
      token = (await r.json()).token; sessionStorage.setItem('dm_fisc', token);
      $('cred').value = ''; mostrar(true); await buscar(true);
    } catch (err) { $('err').textContent = err.message; }
  };
  $('f-buscar').onsubmit = (e) => { e.preventDefault(); buscar(true).catch((err) => alert(err.message)); };
  $('mas').onclick = () => buscar(false).catch((err) => alert(err.message));
  $('salir').onclick = () => { api('auth/logout', { method: 'POST' }).finally(salir); };
  $('imprimir').onclick = () => window.print();
  $('verificar').onclick = async () => {
    try {
      const r = await (await api('auditoria/verificar')).json();
      $('cadena').className = r.integra ? 'ok' : 'mal';
      $('cadena').textContent = r.ok ? 'Cadena de auditoría íntegra (' + r.total + ' registros).' : 'La cadena de auditoría presenta registros alterados.';
    } catch (err) { alert(err.message); }
  };
  if (token) { mostrar(true); buscar(true).catch(() => salir()); } else mostrar(false);
})();`;
