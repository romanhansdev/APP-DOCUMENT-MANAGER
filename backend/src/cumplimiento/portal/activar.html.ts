/**
 * Página donde el trabajador crea su clave personal con el enlace que llegó a
 * su correo. El token viaja en la URL, así que la página no envía Referer y no
 * carga nada externo.
 */
export const ACTIVAR_HTML = `<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex">
<title>Crear mi clave · Document Manager</title>
<style>
  :root { --tinta:#1c1d2b; --suave:#6b6f80; --acento:#4f46e5; --fondo:#f4f5fb; }
  * { box-sizing:border-box; }
  body { margin:0; font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif; background:var(--fondo); color:var(--tinta); }
  main { max-width:420px; margin:48px auto; background:#fff; border-radius:24px; padding:32px 28px; box-shadow:0 20px 50px rgba(28,29,43,.08); }
  h1 { font-size:22px; margin:0 0 6px; }
  p { color:var(--suave); line-height:1.5; margin:0 0 20px; font-size:15px; }
  label { display:block; font-size:13px; font-weight:600; margin:14px 0 6px; }
  input { width:100%; padding:14px 16px; border-radius:14px; border:1px solid #d9dbe7; font-size:16px; }
  button { width:100%; margin-top:22px; padding:15px; border:0; border-radius:16px; background:var(--tinta); color:#fff; font-size:16px; font-weight:600; }
  button:disabled { opacity:.5; }
  .msg { margin-top:16px; font-size:14px; min-height:20px; }
  .error { color:#c0392b; } .ok { color:#1e8449; }
</style>
</head>
<body>
<main>
  <h1>Crea tu clave personal</h1>
  <p>Con esta clave firmas tus entregas de EPP, charlas y documentos. Nadie de la empresa la conoce ni puede usarla.</p>
  <form id="f" autocomplete="off">
    <label for="c1">Clave (mínimo 8 caracteres)</label>
    <input id="c1" type="password" minlength="8" required autocomplete="new-password">
    <label for="c2">Repite la clave</label>
    <input id="c2" type="password" minlength="8" required autocomplete="new-password">
    <button id="b" type="submit">Guardar mi clave</button>
    <div id="m" class="msg" role="status"></div>
  </form>
</main>
<script src="activar.js"></script>
</body>
</html>`;

export const ACTIVAR_JS = `(function () {
  var token = new URLSearchParams(location.search).get('token') || '';
  // Saca el token de la barra de direcciones y del historial.
  history.replaceState(null, '', location.pathname);
  var f = document.getElementById('f'), m = document.getElementById('m'), b = document.getElementById('b');
  function aviso(t, clase) { m.textContent = t; m.className = 'msg ' + clase; }
  if (!token) { aviso('El enlace no es válido. Pide uno nuevo a tu empleador.', 'error'); b.disabled = true; }
  f.addEventListener('submit', function (e) {
    e.preventDefault();
    var c1 = document.getElementById('c1').value, c2 = document.getElementById('c2').value;
    if (c1.length < 8) return aviso('La clave debe tener al menos 8 caracteres.', 'error');
    if (c1 !== c2) return aviso('Las claves no coinciden.', 'error');
    b.disabled = true; aviso('Guardando…', '');
    fetch('trabajador/activar', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ token: token, clave: c1 })
    }).then(function (r) {
      return r.json().catch(function () { return {}; }).then(function (j) {
        if (r.ok) { f.reset(); aviso('Listo. Ya puedes ingresar desde la app con tu RUT y tu clave.', 'ok'); return; }
        b.disabled = false;
        aviso((j && j.mensaje) || 'No se pudo guardar. El enlace puede haber vencido.', 'error');
      });
    }).catch(function () { b.disabled = false; aviso('Sin conexión. Intenta de nuevo.', 'error'); });
  });
})();`;
