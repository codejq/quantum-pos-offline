/// The browser page of web access. The server fills in __LANG__, __DIR__,
/// __TITLE__ and __T__ (the strings in the app's language, as JSON).
const webPage = r'''<!DOCTYPE html>
<html lang="__LANG__" dir="__DIR__">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>__TITLE__</title>
<style>
  :root { --blue: #1565c0; --blue2: #42a5f5; --bg: #f3f6fb; --line: #e1e7f0; --text: #1b2430; --muted: #66738a; }
  * { box-sizing: border-box; }
  body { margin: 0; font-family: system-ui, -apple-system, "Segoe UI", Tahoma, "Noto Sans Arabic", sans-serif;
         background: var(--bg); color: var(--text); }
  header { background: linear-gradient(135deg, var(--blue), var(--blue2)); color: #fff; padding: 18px 24px;
           display: flex; align-items: center; gap: 12px; }
  header h1 { margin: 0; font-size: 20px; font-weight: 600; flex: 1; }
  header small { opacity: .85; font-weight: 400; }
  main { max-width: 1100px; margin: 0 auto; padding: 20px; }
  .card { background: #fff; border: 1px solid var(--line); border-radius: 14px; padding: 18px; margin-bottom: 16px; }
  .bar { display: flex; flex-wrap: wrap; gap: 10px; align-items: center; }
  button, .btn { font: inherit; border: 0; border-radius: 10px; padding: 10px 16px; cursor: pointer;
                 background: var(--blue); color: #fff; display: inline-flex; align-items: center; gap: 8px; }
  button.ghost { background: rgba(255,255,255,.18); }
  button.light { background: #e8f0fb; color: var(--blue); }
  button:disabled { opacity: .6; cursor: default; }
  input[type=search], input[type=password] { font: inherit; padding: 10px 12px; border: 1px solid var(--line);
                 border-radius: 10px; min-width: 220px; background: #fff; }
  .hint { color: var(--muted); font-size: 14px; margin: 10px 0 0; }
  .msg { margin-top: 12px; padding: 10px 12px; border-radius: 10px; background: #e8f5e9; color: #1b5e20; white-space: pre-line; }
  .msg.err { background: #fdecea; color: #b71c1c; }
  table { width: 100%; border-collapse: collapse; font-size: 14px; }
  th, td { padding: 9px 10px; border-bottom: 1px solid var(--line); text-align: start; }
  th { color: var(--muted); font-weight: 600; background: #fafcff; position: sticky; top: 0; }
  td.n { text-align: end; font-variant-numeric: tabular-nums; }
  tr.low td.stock { color: #c62828; font-weight: 600; }
  .scroll { overflow: auto; max-height: 65vh; border: 1px solid var(--line); border-radius: 10px; }
  #login { max-width: 360px; margin: 60px auto; text-align: center; }
  #login input { width: 100%; text-align: center; font-size: 28px; letter-spacing: 8px; margin: 14px 0; }
  #login button { width: 100%; justify-content: center; }
  .count { color: var(--muted); margin-inline-start: auto; }
  [hidden] { display: none !important; }
</style>
</head>
<body>
<header>
  <h1><span id="store"></span> <small id="appname"></small></h1>
  <button id="logout" class="ghost" hidden></button>
</header>
<main>
  <div id="login" class="card" hidden>
    <h2 id="loginTitle"></h2>
    <form id="loginForm">
      <input id="pin" type="password" inputmode="numeric" autocomplete="off" maxlength="6" autofocus>
      <button type="submit" id="loginBtn"></button>
    </form>
    <div id="loginMsg" class="msg err" hidden></div>
  </div>

  <div id="app" hidden>
    <div class="card">
      <div class="bar">
        <button id="export"></button>
        <label class="btn" id="importLabel"><input id="file" type="file" accept=".xlsx,.csv" hidden><span id="importText"></span></label>
        <button id="backup" class="light"></button>
      </div>
      <p class="hint" id="importHint"></p>
      <div id="importMsg" class="msg" hidden></div>
    </div>
    <div class="card">
      <div class="bar" style="margin-bottom:12px">
        <input id="q" type="search">
        <span class="count" id="count"></span>
      </div>
      <div class="scroll">
        <table>
          <thead><tr id="head"></tr></thead>
          <tbody id="rows"></tbody>
        </table>
      </div>
    </div>
  </div>
</main>
<script>
const T = __T__;
const $ = (id) => document.getElementById(id);
const t = (k) => T[k] || k;
let products = [];

document.title = T.store + ' • ' + T.app;
$('store').textContent = T.store;
$('appname').textContent = T.app;
$('logout').textContent = t('web_logout');
$('loginTitle').textContent = t('web_login');
$('pin').placeholder = t('web_pin');
$('loginBtn').textContent = t('web_login_btn');
$('export').textContent = t('export_excel');
$('importText').textContent = t('import_excel');
$('importHint').textContent = t('import_hint');
$('backup').textContent = t('download_backup');
$('q').placeholder = t('search');

const cols = [['name'], ['barcode'], ['category'], ['price', 'n'], ['cost', 'n'], ['stock', 'n'], ['unit']];
for (const [k, cls] of cols) {
  const th = document.createElement('th');
  th.textContent = t(k);
  if (cls) th.style.textAlign = 'end';
  $('head').appendChild(th);
}

async function api(path, opts = {}) {
  opts.headers = Object.assign({ 'X-QP': '1' }, opts.headers || {});
  opts.credentials = 'same-origin';
  const r = await fetch(path, opts);
  if (r.status === 401) { show(false); throw new Error('sign_in'); }
  return r;
}

function show(signedIn) {
  $('login').hidden = signedIn;
  $('app').hidden = !signedIn;
  $('logout').hidden = !signedIn;
  if (!signedIn) setTimeout(() => $('pin').focus(), 0);
}

function msg(el, text, err) {
  el.textContent = text;
  el.classList.toggle('err', !!err);
  el.hidden = !text;
}

const fmt = (v) => Number(v).toLocaleString(document.documentElement.lang, { maximumFractionDigits: 3 });
const money = (v) => Number(v).toLocaleString(document.documentElement.lang, { minimumFractionDigits: 2, maximumFractionDigits: 2 });

function render() {
  const q = $('q').value.trim().toLowerCase();
  const list = q ? products.filter(p => (p.name + ' ' + p.barcode + ' ' + p.category).toLowerCase().includes(q)) : products;
  const body = document.createDocumentFragment();
  for (const p of list) {
    const tr = document.createElement('tr');
    if (p.low) tr.className = 'low';
    const cells = [p.name, p.barcode, p.category, money(p.price), money(p.cost), fmt(p.stock), p.unit];
    cells.forEach((v, i) => {
      const td = document.createElement('td');
      td.textContent = v;
      if (cols[i][1]) td.className = 'n';
      if (cols[i][0] === 'stock') td.classList.add('stock');
      tr.appendChild(td);
    });
    body.appendChild(tr);
  }
  $('rows').replaceChildren(body);
  $('count').textContent = t('web_count').replace('{n}', list.length);
}

async function load() {
  const r = await api('/api/products');
  products = await r.json();
  show(true);
  render();
}

$('loginForm').addEventListener('submit', async (e) => {
  e.preventDefault();
  msg($('loginMsg'), '');
  const r = await fetch('/api/login', {
    method: 'POST', credentials: 'same-origin',
    headers: { 'X-QP': '1', 'Content-Type': 'application/json' },
    body: JSON.stringify({ pin: $('pin').value })
  });
  if (r.ok) { $('pin').value = ''; load(); return; }
  const j = await r.json().catch(() => ({}));
  msg($('loginMsg'), t(j.error || 'web_bad_pin'), true);
  $('pin').select();
});

$('logout').onclick = async () => { await api('/api/logout', { method: 'POST' }).catch(() => {}); show(false); };
$('export').onclick = () => { location.href = '/api/products.xlsx'; };
$('backup').onclick = () => { location.href = '/api/backup'; };
$('q').oninput = render;

$('file').onchange = async () => {
  const f = $('file').files[0];
  if (!f) return;
  const box = $('importMsg');
  msg(box, t('importing'));
  try {
    const r = await api('/api/products/import', { method: 'POST', body: f, headers: { 'X-File-Name': encodeURIComponent(f.name) } });
    const j = await r.json().catch(() => ({}));
    if (!r.ok) { msg(box, j.error || t('web_error'), true); return; }
    let text = t('import_done').replace('{a}', j.added).replace('{u}', j.updated).replace('{s}', j.skipped);
    if (j.errors && j.errors.length) text += '\n' + j.errors.join('\n');
    msg(box, text, j.skipped > 0 && j.added + j.updated === 0);
    load();
  } catch (e) {
    if (e.message !== 'sign_in') msg(box, t('web_error'), true);
  } finally {
    $('file').value = '';
  }
};

load().catch(() => show(false));
</script>
</body>
</html>
''';
