/// The browser version of the app: one page that talks to the phone's JSON
/// API. The server fills in __LANG__, __DIR__, __TITLE__ and __META__
/// (translations and shop settings as JSON).
const webPage = r'''<!DOCTYPE html>
<html lang="__LANG__" dir="__DIR__">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>__TITLE__</title>
<style>
  :root { --blue: #1565c0; --blue2: #42a5f5; --bg: #f3f6fb; --line: #e1e7f0; --text: #1b2430; --muted: #66738a;
          --red: #c62828; --green: #2e7d32; --card: #fff; }
  * { box-sizing: border-box; }
  html, body { height: 100%; }
  body { margin: 0; font-family: system-ui, -apple-system, "Segoe UI", Tahoma, "Noto Sans Arabic", sans-serif;
         background: var(--bg); color: var(--text); font-size: 15px; }
  a { color: var(--blue); text-decoration: none; }
  header { background: linear-gradient(135deg, var(--blue), var(--blue2)); color: #fff; padding: 12px 20px;
           display: flex; align-items: center; gap: 12px; position: sticky; top: 0; z-index: 5; }
  header h1 { margin: 0; font-size: 19px; font-weight: 600; flex: 1; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  header small { opacity: .85; font-weight: 400; }
  .layout { display: flex; min-height: calc(100% - 56px); }
  nav { width: 210px; flex: none; background: #fff; border-inline-end: 1px solid var(--line); padding: 10px 8px; }
  nav a { display: flex; align-items: center; gap: 10px; padding: 10px 12px; border-radius: 10px; color: var(--text); margin-bottom: 2px; }
  nav a .dot { width: 10px; height: 10px; border-radius: 50%; flex: none; }
  nav a.on { background: #e8f0fb; color: var(--blue); font-weight: 600; }
  main { flex: 1; padding: 20px; min-width: 0; }
  .wrap { max-width: 1200px; margin: 0 auto; }
  h2 { margin: 0 0 14px; font-size: 21px; display: flex; align-items: center; gap: 10px; flex-wrap: wrap; }
  h2 .grow { flex: 1; }
  h2 button, h2 .btn { font-size: 15px; font-weight: 500; }
  h3 { margin: 0 0 10px; font-size: 16px; }
  .card { background: var(--card); border: 1px solid var(--line); border-radius: 14px; padding: 16px; margin-bottom: 14px; }
  .bar { display: flex; flex-wrap: wrap; gap: 8px; align-items: center; }
  .grow { flex: 1; }
  button, .btn { font: inherit; border: 0; border-radius: 10px; padding: 9px 14px; cursor: pointer; background: var(--blue);
                 color: #fff; display: inline-flex; align-items: center; justify-content: center; gap: 6px; white-space: nowrap; }
  button.light, .btn.light { background: #e8f0fb; color: var(--blue); }
  button.ghost { background: rgba(255,255,255,.18); }
  button.danger { background: #fdecea; color: var(--red); }
  button.big { padding: 14px 18px; font-size: 18px; width: 100%; }
  button.chip { background: #fff; color: var(--text); border: 1px solid var(--line); padding: 7px 12px; border-radius: 20px; }
  button.chip.on { background: var(--blue); color: #fff; border-color: var(--blue); }
  button:disabled { opacity: .55; cursor: default; }
  input, select, textarea { font: inherit; padding: 9px 11px; border: 1px solid var(--line); border-radius: 10px; background: #fff; color: var(--text); min-width: 0; }
  input:focus, select:focus, textarea:focus { outline: 2px solid #90caf9; border-color: transparent; }
  input[type=checkbox] { width: 18px; height: 18px; }
  label.f { display: flex; flex-direction: column; gap: 4px; font-size: 13px; color: var(--muted); }
  label.f input, label.f select, label.f textarea { font-size: 15px; color: var(--text); }
  label.c { display: flex; align-items: center; gap: 8px; }
  .form { display: grid; grid-template-columns: repeat(auto-fill, minmax(200px, 1fr)); gap: 12px; }
  .form .wide { grid-column: 1 / -1; }
  table { width: 100%; border-collapse: collapse; }
  th, td { padding: 9px 10px; border-bottom: 1px solid var(--line); text-align: start; vertical-align: middle; }
  th { color: var(--muted); font-weight: 600; font-size: 13px; background: #fafcff; position: sticky; top: 0; }
  td.n, th.n { text-align: end; font-variant-numeric: tabular-nums; white-space: nowrap; }
  tr.click { cursor: pointer; }
  tr.click:hover td { background: #f6f9fe; }
  .scroll { overflow: auto; max-height: 68vh; border: 1px solid var(--line); border-radius: 10px; background: #fff; }
  .muted { color: var(--muted); }
  .red { color: var(--red); }
  .green { color: var(--green); }
  .tag { font-size: 12px; padding: 2px 8px; border-radius: 10px; background: #eef2f7; color: var(--muted); }
  .tag.red { background: #fdecea; color: var(--red); }
  .tag.green { background: #e8f5e9; color: var(--green); }
  .kv { display: flex; justify-content: space-between; gap: 12px; padding: 5px 0; }
  .kv.b { font-weight: 700; font-size: 17px; }
  .stats { display: grid; grid-template-columns: repeat(auto-fill, minmax(200px, 1fr)); gap: 12px; margin-bottom: 14px; }
  .stat { background: linear-gradient(135deg, var(--blue), var(--blue2)); color: #fff; border-radius: 14px; padding: 16px; }
  .stat small { opacity: .85; display: block; margin-bottom: 4px; }
  .stat b { font-size: 22px; }
  .stat.warn { background: linear-gradient(135deg, #ef6c00, #ffa726); }
  .upgrade { display: block; margin-top: 14px; padding: 12px 16px; border-radius: 14px; background: #E3F2FD; color: #0D47A1; font-weight: 600; font-size: 14px; }
  .tiles { display: grid; grid-template-columns: repeat(auto-fill, minmax(150px, 1fr)); gap: 12px; }
  .tile { background: #fff; border: 1px solid var(--line); border-radius: 14px; padding: 18px 10px; text-align: center; color: var(--text); font-weight: 600; }
  .tile span { display: block; width: 44px; height: 44px; border-radius: 12px; margin: 0 auto 10px; }
  .sell { display: grid; grid-template-columns: 1fr 400px; gap: 14px; align-items: start; }
  .pgrid { display: grid; grid-template-columns: repeat(auto-fill, minmax(140px, 1fr)); gap: 8px; max-height: 64vh; overflow: auto; padding: 2px; }
  .pbtn { background: #fff; color: var(--text); border: 1px solid var(--line); border-radius: 12px; padding: 10px; min-height: 92px;
          flex-direction: column; justify-content: space-between; text-align: center; white-space: normal; }
  .pbtn:hover { border-color: var(--blue2); }
  .pbtn b { color: var(--blue); }
  .pbtn.out { background: #fdecea; }
  .cart td { padding: 6px 4px; }
  .cart input { width: 70px; padding: 6px; text-align: center; }
  .qty { display: inline-flex; align-items: center; gap: 4px; }
  .qty button { padding: 4px 9px; }
  .totals { background: #e8f0fb; border-radius: 12px; padding: 10px 14px; margin: 10px 0; }
  .chart { display: flex; align-items: flex-end; gap: 3px; height: 150px; padding-top: 6px; }
  .chart div { flex: 1; display: flex; flex-direction: column; align-items: center; justify-content: flex-end; height: 100%; min-width: 0; }
  .chart i { display: block; width: 100%; max-width: 38px; border-radius: 5px 5px 2px 2px; background: linear-gradient(0deg, var(--blue), var(--blue2)); }
  .chart small { font-size: 11px; color: var(--muted); margin-top: 4px; height: 14px; }
  .modal { position: fixed; inset: 0; background: rgba(15, 25, 40, .45); display: flex; align-items: center; justify-content: center; z-index: 20; padding: 16px; }
  .modal > div { background: #fff; border-radius: 16px; padding: 20px; width: 100%; max-width: 560px; max-height: 90vh; overflow: auto; }
  .modal .actions { display: flex; gap: 8px; justify-content: flex-end; margin-top: 16px; flex-wrap: wrap; }
  #toast { position: fixed; bottom: 20px; inset-inline-start: 50%; transform: translateX(-50%); background: #263238; color: #fff;
           padding: 12px 18px; border-radius: 12px; z-index: 30; max-width: 90vw; white-space: pre-line; }
  [dir=rtl] #toast { transform: translateX(50%); }
  #toast.err { background: var(--red); }
  #login { max-width: 360px; margin: 60px auto; text-align: center; }
  #login input { width: 100%; text-align: center; font-size: 28px; letter-spacing: 8px; margin: 14px 0; }
  #login button { width: 100%; }
  .empty { text-align: center; color: var(--muted); padding: 30px; }
  [hidden] { display: none !important; }
  @media (max-width: 900px) {
    .layout { flex-direction: column; }
    nav { width: auto; display: flex; overflow-x: auto; border-inline-end: 0; border-bottom: 1px solid var(--line); padding: 6px; }
    nav a { white-space: nowrap; margin: 0 2px; }
    .sell { grid-template-columns: 1fr; }
    main { padding: 12px; }
  }
</style>
</head>
<body>
<header>
  <h1><span id="store"></span> <small id="appname"></small></h1>
  <button id="logout" class="ghost" hidden></button>
</header>
<div id="login" class="card" hidden>
  <h2 id="loginTitle" style="justify-content:center"></h2>
  <form id="loginForm">
    <input id="pin" type="password" inputmode="numeric" autocomplete="off" maxlength="6">
    <button type="submit" id="loginBtn"></button>
  </form>
</div>
<div class="layout" id="shell" hidden>
  <nav id="nav"></nav>
  <main><div class="wrap" id="view"></div></main>
</div>
<div id="toast" hidden></div>
<script>
'use strict';
let M = __META__;
const T = M.t;
const t = (k) => T[k] || k;
const $ = (id) => document.getElementById(id);

// ------------------------------------------------------------------ helpers
function h(tag, props, ...kids) {
  const el = document.createElement(tag);
  for (const [k, v] of Object.entries(props || {})) {
    if (v == null || v === false) continue;
    if (k.startsWith('on')) el.addEventListener(k.slice(2), v);
    else if (k === 'class') el.className = v;
    else if (k === 'style') el.style.cssText = v;
    else if (k === 'value') el.value = v;
    else if (k === 'checked') el.checked = !!v;
    else el.setAttribute(k, v === true ? '' : v);
  }
  add(el, kids);
  return el;
}
// Like replaceChildren, but skips null and false (replaceChildren would print them).
function fill(el, ...kids) { el.replaceChildren(); return add(el, kids); }
function add(el, kids) {
  for (const k of kids.flat(9)) {
    if (k == null || k === false) continue;
    el.appendChild(k instanceof Node ? k : document.createTextNode(String(k)));
  }
  return el;
}
const nf = (d) => new Intl.NumberFormat('en', { minimumFractionDigits: d, maximumFractionDigits: d });
function money(v) {
  const n = nf(M.decimals).format(Number(v) || 0);
  return M.rtl ? n + ' ' + M.currency : M.currency + ' ' + n;
}
const num = (v) => { const x = Number(v) || 0; return Number.isInteger(x) ? String(x) : String(Math.round(x * 1000) / 1000); };
const r2 = (v) => Math.round((Number(v) || 0) * 100) / 100;
const dt = (iso) => iso ? iso.slice(0, 10).replaceAll('-', '/') + '  ' + iso.slice(11, 16) : '';
const day = (iso) => iso ? iso.slice(0, 10).replaceAll('-', '/') : '';
const parse = (s) => {
  let v = String(s ?? '').trim().replace(/[٠-٩]/g, (c) => c.charCodeAt(0) - 0x660).replace('٫', '.');
  if (v.includes(',') && !v.includes('.')) v = v.replace(',', '.'); else v = v.replaceAll(',', '');
  const n = parseFloat(v);
  return isNaN(n) ? null : n;
};
const ymd = (d) => d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0') + '-' + String(d.getDate()).padStart(2, '0');

let toastTimer;
function toast(msg, err) {
  const el = $('toast');
  el.textContent = msg;
  el.className = err ? 'err' : '';
  el.hidden = false;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => (el.hidden = true), err ? 6000 : 3000);
}

class SignIn extends Error {}
async function api(path, body) {
  const opts = { credentials: 'same-origin', headers: { 'X-QP': '1' } };
  if (body !== undefined) {
    opts.method = 'POST';
    opts.headers['Content-Type'] = 'application/json';
    opts.body = JSON.stringify(body);
  }
  const r = await fetch(path, opts);
  if (r.status === 401) { showLogin(); throw new SignIn(); }
  const j = await r.json().catch(() => ({}));
  if (!r.ok) throw new Error(j.error ? t(j.error) : t('web_error'));
  return j;
}
// Runs an action and shows its error, if any, as a toast.
async function run(fn) {
  try { return await fn(); } catch (e) { if (!(e instanceof SignIn)) toast(e.message || t('web_error'), true); }
}

function modal(title, body, buttons) {
  return new Promise((resolve) => {
    const close = (v) => { m.remove(); resolve(v); };
    const m = h('div', { class: 'modal', onclick: (e) => { if (e.target === m) close(null); } },
      h('div', {}, h('h3', {}, title), body,
        h('div', { class: 'actions' }, buttons.map(([label, value, cls]) =>
          h('button', { class: cls || (value ? '' : 'light'), type: 'button', onclick: () => close(value) }, label)))));
    document.body.appendChild(m);
    const first = m.querySelector('input, select, textarea');
    if (first) first.focus();
    m.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') close(null);
      if (e.key === 'Enter' && e.target.tagName === 'INPUT') { e.preventDefault(); close(buttons[buttons.length - 1][1]); }
    });
  });
}
const confirmBox = (text) => modal(text, null, [[t('cancel'), null], [t('ok'), true, 'danger']]);

const field = (label, input, cls) => h('label', { class: 'f' + (cls ? ' ' + cls : '') }, label, input);
const kv = (k, v, cls) => h('div', { class: 'kv' + (cls ? ' ' + cls : '') }, h('span', {}, k), h('span', {}, v));
const empty = () => h('div', { class: 'empty' }, t('nothing'));
function table(cols, rows, onclick) {
  if (!rows.length) return empty();
  return h('div', { class: 'scroll' }, h('table', {},
    h('thead', {}, h('tr', {}, cols.map(([label, n]) => h('th', { class: n ? 'n' : null }, label)))),
    h('tbody', {}, rows.map((r) => h('tr', { class: onclick ? 'click' : null, onclick: onclick ? () => onclick(r) : null },
      cols.map(([, n, f]) => { const v = f(r); return h('td', { class: n ? 'n' : null }, v); }))))));
}
function chart(series, monthly) {
  const max = Math.max(0, ...series.map((s) => s.total));
  const every = series.length <= 16 ? 1 : Math.ceil(series.length / 8);
  return h('div', { class: 'chart' }, series.map((s, i) => h('div', { title: (monthly ? s.date.slice(0, 7) : day(s.date)) + '  ' + money(s.total) },
    h('i', { style: 'height:' + (max ? Math.max(2, s.total / max * 100) : 2) + '%' }),
    h('small', {}, i % every ? '' : String(Number(monthly ? s.date.slice(5, 7) : s.date.slice(8, 10)))))));
}

// A period picker: today / week / month / year / custom.
function periodBar(state, onchange) {
  const now = new Date();
  const today = new Date(now.getFullYear(), now.getMonth(), now.getDate());
  const presets = {
    today: () => [today, today],
    this_week: () => {
      const start = M.rtl ? 6 : 1;
      const back = (today.getDay() - start + 7) % 7;
      return [new Date(today.getFullYear(), today.getMonth(), today.getDate() - back), today];
    },
    this_month: () => [new Date(now.getFullYear(), now.getMonth(), 1), new Date(now.getFullYear(), now.getMonth() + 1, 0)],
    this_year: () => [new Date(now.getFullYear(), 0, 1), new Date(now.getFullYear(), 11, 31)],
  };
  if (!state.from) { const [f, to] = presets[state.preset || 'this_month'](); state.preset = state.preset || 'this_month'; state.from = ymd(f); state.to = ymd(to); }
  const from = h('input', { type: 'date', value: state.from, onchange: () => { state.preset = 'custom'; state.from = from.value; onchange(); } });
  const to = h('input', { type: 'date', value: state.to, onchange: () => { state.preset = 'custom'; state.to = to.value; onchange(); } });
  return h('div', { class: 'bar', style: 'margin-bottom:12px' },
    Object.keys(presets).map((k) => h('button', { class: 'chip' + (state.preset === k ? ' on' : ''), onclick: () => {
      const [f, e] = presets[k](); state.preset = k; state.from = ymd(f); state.to = ymd(e); onchange();
    } }, t(k))),
    h('span', { class: 'muted', style: 'margin-inline-start:8px' }, t('from')), from, h('span', { class: 'muted' }, t('to')), to);
}
const q = (s) => '?from=' + s.from + '&to=' + s.to;

// ------------------------------------------------------------------ shell
const pages = [
  ['home', '#1565C0'], ['sell', '#1565C0'], ['products', '#00897B'], ['invoices', '#5E35B1'], ['customers', '#0288D1'],
  ['suppliers', '#6D4C41'], ['purchases', '#EF6C00'], ['expenses', '#D81B60'], ['reports', '#2E7D32'], ['settings', '#546E7A'],
];
if (M.bookings) pages.splice(2, 0, ['appointments', '#7B1FA2'], ['staff', '#455A64']);
function showLogin() {
  $('shell').hidden = true; $('logout').hidden = true; $('login').hidden = false;
  setTimeout(() => $('pin').focus(), 0);
}
function showApp() {
  $('login').hidden = true; $('shell').hidden = false; $('logout').hidden = false;
  route();
}
function header() {
  $('store').textContent = M.store;
  $('appname').textContent = t('app');
  document.title = M.store + ' • ' + t('app');
}
header();
$('logout').textContent = t('web_logout');
$('loginTitle').textContent = t('web_login');
$('pin').placeholder = t('web_pin');
$('loginBtn').textContent = t('web_login_btn');
$('loginForm').addEventListener('submit', async (e) => {
  e.preventDefault();
  const r = await fetch('/api/login', { method: 'POST', credentials: 'same-origin',
    headers: { 'X-QP': '1', 'Content-Type': 'application/json' }, body: JSON.stringify({ pin: $('pin').value }) });
  if (r.ok) { $('pin').value = ''; showApp(); return; }
  const j = await r.json().catch(() => ({}));
  toast(t(j.error || 'web_bad_pin'), true);
  $('pin').select();
});
$('logout').onclick = async () => { await api('/api/logout', {}).catch(() => {}); showLogin(); };
window.addEventListener('hashchange', route);

const views = {};
let lastParties = 'customers'; // which list a party page belongs to, for the menu
const back = () => M.rtl ? '› ' : '‹ ';
let page = 0; // guards against an older page rendering over a newer one
async function route() {
  const [name, arg] = (location.hash.slice(2) || 'home').split('/');
  if (name === 'customers' || name === 'suppliers') lastParties = name;
  const fn = views[name] || views.home;
  fill($('nav'), ...pages.map(([p, c]) => h('a', { href: '#/' + p, class: name === p || (name === 'invoice' && p === 'invoices') ||
    (name === 'party' && p === lastParties) || (name === 'purchase' && p === 'purchases') || (name === 'commissions' && p === 'reports') ? 'on' : null },
    h('span', { class: 'dot', style: 'background:' + c }), t(p))));
  const mine = ++page;
  const view = $('view');
  try {
    const el = await fn(arg);
    if (mine === page) fill(view, el);
  } catch (e) {
    if (!(e instanceof SignIn) && mine === page) fill(view, h('div', { class: 'card red' }, e.message || t('web_error')));
  }
}
const go = (hash) => { if (location.hash === hash) route(); else location.hash = hash; };

// ------------------------------------------------------------------ home
views.home = async () => h('div', {},
  h('div', { class: 'tiles' }, pages.slice(1).map(([p, c]) => h('a', { class: 'tile', href: '#/' + p }, h('span', { style: 'background:' + c }), t(p)))),
  h('a', { class: 'upgrade', target: '_blank', rel: 'noopener',
    href: M.lang === 'ar' ? 'https://www.quantum-billing.com/ar/' : 'https://www.quantum-billing.com/en' }, t('upgrade_banner')));

// ------------------------------------------------------------------ sell
const cart = { lines: [], discount: '', pct: false, service: null, method: 'cash', paid: '', customer: '', note: '', staff: '' };
function resetCart() { Object.assign(cart, { lines: [], discount: '', pct: false, service: null, method: 'cash', paid: '', customer: '', note: '', staff: '' }); }

views.sell = async () => {
  const [products, customers, cats, staff] = await Promise.all([api('/api/products'), api('/api/parties?kind=C'), api('/api/categories'),
    M.bookings ? api('/api/staff') : []]);
  const staffOptions = (value) => { const s = h('select', {}, h('option', { value: '' }, t('no_staff')), staff.map((x) => h('option', { value: x.id }, x.name))); s.value = value || ''; return s; };
  const byId = new Map(products.map((p) => [p.id, p]));
  cart.lines = cart.lines.filter((l) => byId.has(l.id));
  if (cart.service === null) cart.service = M.servicePct;
  let cat = null;
  const search = h('input', { type: 'search', placeholder: t('search_or_scan'), class: 'grow', autofocus: true });
  const chips = h('div', { class: 'bar' });
  const grid = h('div', { class: 'pgrid' });
  const lines = h('div', {});
  const totalsBox = h('div', { class: 'totals' });
  const payBtn = h('button', { class: 'big' }, t('pay'));

  function addProduct(p, qty = 1) {
    const l = cart.lines.find((x) => x.id === p.id && (x.staff || '') === (cart.staff || ''));
    if (l) l.qty = r2(l.qty + qty); else cart.lines.push({ id: p.id, qty, price: p.price, staff: cart.staff || '' });
    drawCart();
  }
  function drawGrid() {
    const s = search.value.trim().toLowerCase();
    const list = products.filter((p) => (!cat || p.category === cat) && (!s || p.name.toLowerCase().includes(s) || p.barcode === s));
    fill(grid, ...(list.length ? list.map((p) => h('button', { class: 'pbtn' + (p.trackStock && p.stock <= 0 ? ' out' : ''), onclick: () => addProduct(p) },
      h('span', {}, p.name), h('b', {}, money(p.price)), p.trackStock ? h('small', { class: p.low ? 'red' : 'muted' }, num(p.stock)) : null)) : [empty()]));
    fill(chips, ...(cats.length ? [null, ...cats].map((c) => h('button', { class: 'chip' + (cat === c ? ' on' : ''), onclick: () => { cat = c; drawGrid(); } }, c || t('all'))) : []));
  }
  search.addEventListener('input', drawGrid);
  // Barcode scanners type the code and press Enter.
  search.addEventListener('keydown', (e) => {
    if (e.key !== 'Enter') return;
    const s = search.value.trim();
    const p = products.find((x) => x.barcode && x.barcode === s) ||
      (products.filter((x) => x.name.toLowerCase().includes(s.toLowerCase())).length === 1 ? products.find((x) => x.name.toLowerCase().includes(s.toLowerCase())) : null);
    if (p) { addProduct(p); search.value = ''; drawGrid(); } else toast(t('not_found'), true);
  });

  let quoteTimer, quoteSeq = 0;
  function body() {
    return { lines: cart.lines.map((l) => ({ id: l.id, qty: l.qty, price: l.price, staff: l.staff || null })), discount: parse(cart.discount) || 0, pct: cart.pct,
      service: parse(cart.service) || 0, method: cart.method, paid: cart.paid === '' ? null : parse(cart.paid), customer: cart.customer || null, note: cart.note };
  }
  function quote() {
    clearTimeout(quoteTimer);
    quoteTimer = setTimeout(async () => {
      const mine = ++quoteSeq;
      const r = await run(() => api('/api/sale/quote', body()));
      if (!r || mine !== quoteSeq) return;
      const paid = cart.paid === '' ? (cart.method === 'credit' ? 0 : r.total) : (parse(cart.paid) || 0);
      const change = r2(paid - r.total);
      fill(totalsBox, 
        kv(t('subtotal'), money(r.subtotal)),
        r.discount > 0 ? kv(t('discount'), '- ' + money(r.discount)) : null,
        r.service > 0 ? kv(t('service') + ' ' + num(r.servicePct) + '%', money(r.service)) : null,
        M.taxMode !== 'none' ? kv(t('tax') + ' ' + num(M.taxRate) + '%', money(r.tax)) : null,
        kv(t('total'), money(r.total), 'b'),
        change > 0.004 ? kv(t('change'), money(change), 'b green') : null,
        change < -0.004 ? kv(t('due'), money(-change), 'b red') : null);
      payBtn.textContent = t('pay') + '  ' + money(r.total);
    }, 120);
  }
  function drawCart() {
    payBtn.disabled = !cart.lines.length;
    if (!cart.lines.length) { fill(lines, h('div', { class: 'empty' }, t('cart_empty'))); quote(); return; }
    fill(lines, h('table', { class: 'cart' }, h('tbody', {}, cart.lines.map((l) => {
      const p = byId.get(l.id);
      const qty = h('input', { value: num(l.qty), inputmode: 'decimal', onchange: () => { const v = parse(qty.value); if (v != null) { l.qty = v; } if (!(l.qty > 0)) cart.lines.splice(cart.lines.indexOf(l), 1); drawCart(); } });
      const price = h('input', { value: num(l.price), inputmode: 'decimal', title: t('price'), onchange: () => { const v = parse(price.value); if (v != null && v >= 0) l.price = v; drawCart(); } });
      // Who does this item, when the store has staff.
      let who = null;
      if (staff.length) { who = staffOptions(l.staff); who.style.marginTop = '4px'; who.onchange = () => { l.staff = who.value; }; }
      return h('tr', {},
        h('td', {}, h('div', {}, p.name), h('small', { class: 'muted' }, money(l.price * l.qty)), who),
        h('td', {}, price),
        h('td', { class: 'n' }, h('span', { class: 'qty' },
          h('button', { class: 'light', onclick: () => { l.qty = r2(l.qty - 1); if (l.qty <= 0) cart.lines.splice(cart.lines.indexOf(l), 1); drawCart(); } }, '−'),
          qty,
          h('button', { class: 'light', onclick: () => { l.qty = r2(l.qty + 1); drawCart(); } }, '+'))));
    }))));
    quote();
  }

  const customer = h('select', { onchange: () => { cart.customer = customer.value; quote(); } },
    h('option', { value: '' }, t('walk_in')), customers.map((c) => h('option', { value: c.id }, c.name + (Math.abs(c.balance) > 0.004 ? ' (' + money(c.balance) + ')' : ''))));
  customer.value = cart.customer;
  const discount = h('input', { value: cart.discount, inputmode: 'decimal', style: 'width:100%', oninput: () => { cart.discount = discount.value; quote(); } });
  const pct = h('select', { onchange: () => { cart.pct = pct.value === '%'; quote(); } }, h('option', {}, M.currency), h('option', {}, '%'));
  pct.value = cart.pct ? '%' : M.currency;
  const service = h('input', { value: num(cart.service), inputmode: 'decimal', style: 'width:100%', oninput: () => { cart.service = service.value; quote(); } });
  const methods = h('div', { class: 'bar' });
  const paid = h('input', { value: cart.paid, inputmode: 'decimal', style: 'width:100%', oninput: () => { cart.paid = paid.value; quote(); } });
  const drawMethods = () => fill(methods, ...['cash', 'card', 'transfer', 'credit'].map((m) =>
    h('button', { class: 'chip' + (cart.method === m ? ' on' : ''), onclick: () => { cart.method = m; if (m === 'credit') { cart.paid = ''; paid.value = ''; } drawMethods(); quote(); } }, t(m))));
  drawMethods();
  const note = h('input', { value: cart.note, style: 'width:100%', oninput: () => { cart.note = note.value; } });
  const doneBy = staffOptions(cart.staff);
  doneBy.onchange = () => { cart.staff = doneBy.value; cart.lines.forEach((l) => { l.staff = doneBy.value; }); drawCart(); };

  payBtn.onclick = async () => {
    payBtn.disabled = true;
    const r = await run(() => api('/api/sale', body()));
    payBtn.disabled = false;
    if (!r) return;
    resetCart();
    if (r.warning) toast(r.warning, true);
    const again = await modal(t('sale_saved'), h('div', {},
      r.change > 0 ? h('p', { class: 'kv b green' }, h('span', {}, t('change')), h('span', {}, money(r.change))) : null,
      h('p', {}, h('a', { href: '/api/sale/pdf?id=' + r.id, target: '_blank' }, t('receipt_pdf')), '  ·  ',
        h('a', { href: '/api/sale/pdf?a4=1&id=' + r.id, target: '_blank' }, t('a4_invoice')), '  ·  ',
        h('a', { href: '#/invoice/' + r.id }, t('invoice') + ' #' + r.id))),
      [[t('invoice'), 'invoice', 'light'], [t('new_sale'), 'new']]);
    if (again === 'invoice') go('#/invoice/' + r.id); else go('#/sell');
  };

  drawGrid();
  drawCart();
  return h('div', {},
    h('h2', {}, t('sell'), h('span', { class: 'grow' }),
      h('button', { class: 'light', onclick: () => { resetCart(); go('#/sell'); } }, t('clear_cart'))),
    h('div', { class: 'sell' },
      h('div', { class: 'card' }, h('div', { class: 'bar', style: 'margin-bottom:10px' }, search), chips, h('div', { style: 'height:8px' }), grid),
      h('div', { class: 'card' },
        h('h3', {}, t('cart')), lines,
        h('div', { class: 'form', style: 'margin-top:12px;grid-template-columns:1fr 1fr' },
          field(t('customer'), customer, 'wide'),
          staff.length ? field(t('done_by_all'), doneBy, 'wide') : null,
          field(t('discount'), h('div', { class: 'bar' }, h('div', { class: 'grow' }, discount), pct)),
          field(t('service') + ' %', service),
          h('div', { class: 'wide' }, methods),
          field(t('paid'), paid),
          field(t('note'), note)),
        totalsBox, payBtn)));
};

// ------------------------------------------------------------------ invoices
const invoiceState = {};
views.invoices = async () => {
  const list = await api('/api/sales' + q(invoiceState));
  const sum = list.filter((s) => !s.voided).reduce((a, s) => a + s.total, 0);
  return h('div', {},
    h('h2', {}, t('invoices'), h('span', { class: 'grow' }), h('a', { class: 'btn', href: '#/sell' }, t('new_sale'))),
    periodBar(invoiceState, () => go('#/invoices')),
    h('div', { class: 'card bar' }, h('span', {}, t('invoices_count') + ': ' + list.filter((s) => !s.voided).length), h('span', { class: 'grow' }), h('b', {}, money(sum))),
    table([
      ['#', false, (s) => s.id], [t('date'), false, (s) => dt(s.date)], [t('customer'), false, (s) => s.customer || t('walk_in')],
      [t('method'), false, (s) => t(s.method)],
      [t('total'), true, (s) => s.voided ? h('span', { class: 'tag red' }, t('voided')) : money(s.total)],
      [t('due'), true, (s) => !s.voided && s.due > 0.004 ? h('span', { class: 'red' }, money(s.due)) : ''],
    ], list, (s) => go('#/invoice/' + s.id)));
};

views.invoice = async (id) => {
  const s = await api('/api/sale?id=' + encodeURIComponent(id));
  const zatca = s.zatca.map((d) => h('div', { class: 'card bar' },
    h('b', {}, t(d.type === '381' ? 'credit_note' : 'zatca_invoice')),
    h('span', { class: 'tag ' + (d.status === 'reported' ? 'green' : d.status === 'rejected' ? 'red' : '') }, t('zatca_' + d.status)),
    h('span', { class: 'grow muted', style: 'font-size:12px;white-space:pre-line' }, d.status === 'reported' ? '' : d.message),
    d.status !== 'reported' ? h('button', { onclick: async (e) => {
      e.target.disabled = true;
      const r = await run(() => api('/api/zatca/send', { id: d.id }));
      if (r) toast(t('zatca_' + r.status), r.status !== 'reported');
      route();
    } }, t('zatca_send')) : null));
  return h('div', {},
    h('h2', {}, h('a', { href: '#/invoices' }, back()), t('invoice') + ' #' + s.id, s.voided ? h('span', { class: 'tag red' }, t('voided')) : null,
      h('span', { class: 'grow' }),
      h('a', { class: 'btn light', href: '/api/sale/pdf?id=' + s.id, target: '_blank' }, t('receipt_pdf')),
      h('a', { class: 'btn light', href: '/api/sale/pdf?a4=1&id=' + s.id, target: '_blank' }, t('a4_invoice')),
      s.voided ? null : h('button', { class: 'danger', onclick: async () => {
        if (!await confirmBox(t('void_confirm'))) return;
        if (await run(() => api('/api/sale/void', { id: s.id }))) route();
      } }, t('void'))),
    h('div', { class: 'card' },
      kv(t('date'), dt(s.date)), kv(t('customer'), s.customer || t('walk_in')), kv(t('method'), t(s.method)),
      s.note ? kv(t('note'), s.note) : null),
    h('div', { class: 'card' }, table([
      [t('name'), false, (i) => i.name], [t('qty'), true, (i) => num(i.qty)], [t('price'), true, (i) => money(i.price)], [t('total'), true, (i) => money(i.total)],
    ], s.items)),
    h('div', { class: 'card' },
      kv(t('subtotal'), money(s.subtotal)), s.discount > 0 ? kv(t('discount'), '- ' + money(s.discount)) : null,
      s.service > 0 ? kv(t('service'), money(s.service)) : null, s.tax > 0 ? kv(t('tax'), money(s.tax)) : null,
      kv(t('total'), money(s.total), 'b'), kv(t('paid'), money(s.paid)), s.due > 0.004 ? kv(t('due'), money(s.due), 'b red') : null),
    zatca);
};

// ------------------------------------------------------------------ products
async function productForm(p, cats) {
  p = p || { trackStock: true };
  const f = {};
  const inp = (k, attrs) => (f[k] = h('input', Object.assign({ value: p[k] == null ? '' : (typeof p[k] === 'number' ? num(p[k]) : p[k]) }, attrs || {})));
  const list = h('datalist', { id: 'cats' }, cats.map((c) => h('option', { value: c })));
  const track = h('input', { type: 'checkbox', checked: p.trackStock !== false });
  const body = h('div', { class: 'form' },
    field(t('name'), inp('name'), 'wide'), field(t('barcode'), inp('barcode')), field(t('category'), inp('category', { list: 'cats' })),
    field(t('price'), inp('price', { inputmode: 'decimal' })), field(t('cost'), inp('cost', { inputmode: 'decimal' })),
    field(t('stock'), inp('stock', { inputmode: 'decimal' })), field(t('unit'), inp('unit')),
    field(t('low_stock_alert'), inp('lowStock', { inputmode: 'decimal' })), h('label', { class: 'c' }, track, t('track_stock')), list);
  const buttons = [[t('cancel'), null]];
  if (p.id) buttons.unshift([t('delete'), 'delete', 'danger']);
  buttons.push([t('save'), 'save']);
  while (true) {
    const r = await modal(t(p.id ? 'edit_product' : 'add_product'), body, buttons);
    if (!r) return false;
    if (r === 'delete') {
      if (!await confirmBox(t('confirm_delete'))) return false;
      return !!await run(() => api('/api/product/delete', { id: p.id }));
    }
    const data = { id: p.id, trackStock: track.checked };
    for (const k of ['name', 'barcode', 'category', 'unit']) data[k] = f[k].value;
    for (const k of ['price', 'cost', 'stock', 'lowStock']) data[k] = parse(f[k].value) || 0;
    if (await run(() => api('/api/product/save', data))) { toast(t('saved')); return true; }
  }
}

views.products = async (arg) => {
  const [products, cats] = await Promise.all([api('/api/products'), api('/api/categories')]);
  const lowOnly = arg === 'low';
  const search = h('input', { type: 'search', placeholder: t('search'), class: 'grow' });
  const box = h('div', {});
  const draw = () => {
    const s = search.value.trim().toLowerCase();
    const list = products.filter((p) => (!lowOnly || p.low) && (!s || (p.name + ' ' + p.barcode + ' ' + p.category).toLowerCase().includes(s)));
    fill(box, h('p', { class: 'muted' }, t('web_count').replace('{n}', list.length)), table([
      [t('name'), false, (p) => p.name], [t('barcode'), false, (p) => p.barcode], [t('category'), false, (p) => p.category],
      [t('price'), true, (p) => money(p.price)], [t('cost'), true, (p) => money(p.cost)],
      [t('stock'), true, (p) => p.trackStock ? h('span', { class: p.low ? 'red' : '' }, num(p.stock) + (p.unit ? ' ' + p.unit : '')) : '—'],
    ], list, async (p) => { if (await productForm(p, cats)) route(); }));
  };
  search.addEventListener('input', draw);
  const file = h('input', { type: 'file', accept: '.xlsx,.csv', hidden: true, onchange: async () => {
    const f = file.files[0];
    if (!f) return;
    toast(t('importing'));
    try {
      const r = await fetch('/api/products/import', { method: 'POST', credentials: 'same-origin', headers: { 'X-QP': '1' }, body: f });
      if (r.status === 401) return showLogin();
      const j = await r.json().catch(() => ({}));
      if (!r.ok) return toast(j.error || t('web_error'), true);
      let text = t('import_done').replace('{a}', j.added).replace('{u}', j.updated).replace('{s}', j.skipped);
      if (j.errors && j.errors.length) text += '\n' + j.errors.slice(0, 8).join('\n');
      toast(text, j.skipped > 0);
      route();
    } finally { file.value = ''; }
  } });
  draw();
  return h('div', {},
    h('h2', {}, t(lowOnly ? 'low_stock' : 'products'), h('span', { class: 'grow' }),
      h('button', { onclick: async () => { if (await productForm(null, cats)) route(); } }, '+ ' + t('add_product')),
      h('a', { class: 'btn light', href: '/api/products.xlsx' }, t('export_excel')),
      h('button', { class: 'light', onclick: () => file.click() }, t('import_excel')), file),
    h('p', { class: 'muted' }, t('import_hint')),
    h('div', { class: 'card' }, h('div', { class: 'bar', style: 'margin-bottom:10px' }, search), box));
};

// ------------------------------------------------------------------ customers and suppliers
async function partyForm(p, kind) {
  p = p || { kind };
  const f = {};
  const inp = (k) => (f[k] = h('input', { value: p[k] || '' }));
  const r = await modal(t(p.id ? 'edit' : kind === 'S' ? 'add_supplier' : 'add_customer'), h('div', { class: 'form' },
    field(t('name'), inp('name'), 'wide'), field(t('phone'), inp('phone')), field(t('email'), inp('email')),
    field(t('address'), inp('address'), 'wide'), field(t('note'), inp('note'), 'wide')), [[t('cancel'), null], [t('save'), true]]);
  if (!r) return null;
  const data = { id: p.id, kind };
  for (const k of ['name', 'phone', 'email', 'address', 'note']) data[k] = f[k].value;
  return run(() => api('/api/party/save', data));
}
function partiesView(kind) {
  return async () => {
    const list = await api('/api/parties?kind=' + kind);
    const search = h('input', { type: 'search', placeholder: t('search'), class: 'grow' });
    const box = h('div', {});
    const draw = () => {
      const s = search.value.trim().toLowerCase();
      fill(box, table([
        [t('name'), false, (p) => p.name], [t('phone'), false, (p) => p.phone],
        [t('balance'), true, (p) => Math.abs(p.balance) > 0.004 ? h('span', { class: 'red' }, money(p.balance)) : h('span', { class: 'muted' }, t('settled'))],
      ], list.filter((p) => !s || (p.name + ' ' + p.phone).toLowerCase().includes(s)), (p) => go('#/party/' + p.id)));
    };
    search.addEventListener('input', draw);
    draw();
    return h('div', {},
      h('h2', {}, t(kind === 'S' ? 'suppliers' : 'customers'), h('span', { class: 'grow' }),
        h('button', { onclick: async () => { const p = await partyForm(null, kind); if (p) go('#/party/' + p.id); } }, '+ ' + t(kind === 'S' ? 'add_supplier' : 'add_customer'))),
      h('div', { class: 'card' }, h('div', { class: 'bar', style: 'margin-bottom:10px' }, search), box));
  };
}
views.customers = partiesView('C');
views.suppliers = partiesView('S');

views.party = async (id) => {
  const p = await api('/api/party?id=' + encodeURIComponent(id));
  const c = p.kind === 'C';
  lastParties = c ? 'customers' : 'suppliers';
  const owe = p.balance > 0.004 ? t(c ? 'owes_you' : 'you_owe') : p.balance < -0.004 ? t(c ? 'you_owe' : 'owes_you') : t('settled');
  const pay = async () => {
    const amount = h('input', { inputmode: 'decimal', value: p.balance > 0 ? num(p.balance) : '' });
    const note = h('input', {});
    if (!await modal(t(c ? 'receive_payment' : 'make_payment'), h('div', { class: 'form' }, field(t('amount'), amount), field(t('note'), note)),
      [[t('cancel'), null], [t('save'), true]])) return;
    const v = parse(amount.value);
    if (!v) return toast(t('invalid'), true);
    if (await run(() => api('/api/party/payment', { id: p.id, amount: v, note: note.value }))) route();
  };
  return h('div', {},
    h('h2', {}, h('a', { href: '#/' + (c ? 'customers' : 'suppliers') }, back()), p.name, h('span', { class: 'grow' }),
      h('button', { onclick: pay }, t(c ? 'receive_payment' : 'make_payment')),
      h('button', { class: 'light', onclick: async () => { if (await partyForm(p, p.kind)) route(); } }, t('edit')),
      h('button', { class: 'danger', onclick: async () => {
        if (!await confirmBox(t('confirm_delete'))) return;
        if (await run(() => api('/api/party/delete', { id: p.id }))) go('#/' + (c ? 'customers' : 'suppliers'));
      } }, t('delete'))),
    h('div', { class: 'card' },
      kv(t('balance'), h('b', { class: Math.abs(p.balance) > 0.004 ? 'red' : 'green' }, money(Math.abs(p.balance)) + ' · ' + owe)),
      p.phone ? kv(t('phone'), p.phone) : null, p.email ? kv(t('email'), p.email) : null,
      p.address ? kv(t('address'), p.address) : null, p.note ? kv(t('note'), p.note) : null),
    h('h3', {}, t('statement')),
    table([
      [t('date'), false, (e) => dt(e.date)],
      ['', false, (e) => e.type === 'payment' ? t('payment') + (e.note ? ' - ' + e.note : '') : t(e.type) + ' #' + e.id],
      [t('amount'), true, (e) => money(e.amount)],
      [t('due'), true, (e) => e.type !== 'payment' && e.amount - e.paid > 0.004 ? h('span', { class: 'red' }, money(e.amount - e.paid)) : ''],
    ], p.ledger, (e) => e.type === 'sale' ? go('#/invoice/' + e.id) : e.type === 'purchase' ? go('#/purchase/' + e.id) : null));
};

// ------------------------------------------------------------------ purchases
const purchaseState = {};
views.purchases = async () => {
  const list = await api('/api/purchases' + q(purchaseState));
  return h('div', {},
    h('h2', {}, t('purchases'), h('span', { class: 'grow' }), h('a', { class: 'btn', href: '#/purchase/new' }, '+ ' + t('new_purchase'))),
    periodBar(purchaseState, () => go('#/purchases')),
    h('div', { class: 'card bar' }, h('span', {}, t('total')), h('span', { class: 'grow' }), h('b', {}, money(list.reduce((a, p) => a + p.total, 0)))),
    table([
      ['#', false, (p) => p.id], [t('date'), false, (p) => dt(p.date)], [t('supplier'), false, (p) => p.supplier || '—'],
      [t('total'), true, (p) => money(p.total)], [t('due'), true, (p) => p.due > 0.004 ? h('span', { class: 'red' }, money(p.due)) : ''],
    ], list, (p) => go('#/purchase/' + p.id)));
};

views.purchase = async (id) => {
  if (id !== 'new') {
    const p = await api('/api/purchase?id=' + encodeURIComponent(id));
    return h('div', {},
      h('h2', {}, h('a', { href: '#/purchases' }, back()), t('purchase') + ' #' + p.id),
      h('div', { class: 'card' }, kv(t('date'), dt(p.date)), kv(t('supplier'), p.supplier || '—'), p.note ? kv(t('note'), p.note) : null),
      h('div', { class: 'card' }, table([
        [t('name'), false, (i) => i.name], [t('qty'), true, (i) => num(i.qty)], [t('cost'), true, (i) => money(i.cost)], [t('total'), true, (i) => money(i.total)],
      ], p.items)),
      h('div', { class: 'card' }, kv(t('total'), money(p.total), 'b'), kv(t('paid'), money(p.paid)), p.due > 0.004 ? kv(t('due'), money(p.due), 'b red') : null));
  }
  const [products, suppliers] = await Promise.all([api('/api/products'), api('/api/parties?kind=S')]);
  const lines = [];
  const supplier = h('select', {}, h('option', { value: '' }, t('no_customer')), suppliers.map((s) => h('option', { value: s.id }, s.name)));
  const pick = h('select', { class: 'grow', onchange: () => {
    const p = products.find((x) => String(x.id) === pick.value);
    if (p && !lines.some((l) => l.id === p.id)) lines.push({ id: p.id, name: p.name, qty: 1, cost: p.cost });
    pick.value = '';
    draw();
  } }, h('option', { value: '' }, '+ ' + t('add_item')), products.map((p) => h('option', { value: p.id }, p.name + (p.barcode ? ' · ' + p.barcode : ''))));
  const box = h('div', {});
  const totalEl = h('b', {});
  const paid = h('input', { inputmode: 'decimal' });
  const note = h('input', {});
  const update = h('input', { type: 'checkbox', checked: true });
  const total = () => r2(lines.reduce((a, l) => a + l.qty * l.cost, 0));
  function draw() {
    fill(box, lines.length ? h('table', { class: 'cart' }, h('thead', {}, h('tr', {}, h('th', {}, t('name')), h('th', {}, t('qty')), h('th', {}, t('cost')), h('th', { class: 'n' }, t('total')), h('th', {}))),
      h('tbody', {}, lines.map((l) => {
        const qty = h('input', { value: num(l.qty), inputmode: 'decimal', oninput: () => { l.qty = parse(qty.value) || 0; sum(); row.lastChild.previousSibling.textContent = money(l.qty * l.cost); } });
        const cost = h('input', { value: num(l.cost), inputmode: 'decimal', oninput: () => { l.cost = parse(cost.value) || 0; sum(); row.lastChild.previousSibling.textContent = money(l.qty * l.cost); } });
        const row = h('tr', {}, h('td', {}, l.name), h('td', {}, qty), h('td', {}, cost), h('td', { class: 'n' }, money(l.qty * l.cost)),
          h('td', {}, h('button', { class: 'danger', onclick: () => { lines.splice(lines.indexOf(l), 1); draw(); } }, '×')));
        return row;
      }))) : h('div', { class: 'empty' }, t('cart_empty')));
    sum();
  }
  function sum() { totalEl.textContent = money(total()); paid.placeholder = money(total()); }
  draw();
  return h('div', {},
    h('h2', {}, h('a', { href: '#/purchases' }, back()), t('new_purchase')),
    h('div', { class: 'card' },
      h('div', { class: 'form' }, field(t('supplier'), supplier), field(t('add_item'), pick)),
      h('div', { style: 'margin:12px 0' }, box),
      h('div', { class: 'form' }, field(t('paid'), paid), field(t('note'), note), h('label', { class: 'c' }, update, t('update_cost'))),
      h('div', { class: 'totals' }, h('div', { class: 'kv b' }, h('span', {}, t('total')), totalEl)),
      h('button', { class: 'big', onclick: async (e) => {
        e.target.disabled = true;
        const r = await run(() => api('/api/purchase', { supplier: supplier.value || null, paid: paid.value.trim() === '' ? null : parse(paid.value),
          note: note.value, updateCost: update.checked, lines: lines.map((l) => ({ id: l.id, qty: l.qty, cost: l.cost })) }));
        e.target.disabled = false;
        if (r) { toast(t('saved')); go('#/purchase/' + r.id); }
      } }, t('save'))));
};

// ------------------------------------------------------------------ expenses
const expenseState = {};
async function expenseForm(e, cats) {
  e = e || { date: ymd(new Date()) };
  const amount = h('input', { inputmode: 'decimal', value: e.amount ? num(e.amount) : '' });
  const cat = h('input', { value: e.category || '', list: 'ecats' });
  const note = h('input', { value: e.note || '' });
  const date = h('input', { type: 'date', value: (e.date || '').slice(0, 10) });
  const buttons = [[t('cancel'), null], [t('save'), 'save']];
  if (e.id) buttons.unshift([t('delete'), 'delete', 'danger']);
  const r = await modal(t('add_expense'), h('div', { class: 'form' },
    field(t('amount'), amount), field(t('category'), cat), field(t('note'), note, 'wide'), field(t('date'), date),
    h('datalist', { id: 'ecats' }, cats.map((c) => h('option', { value: c })))), buttons);
  if (r === 'delete') return confirmBox(t('confirm_delete')).then((ok) => ok && run(() => api('/api/expense/delete', { id: e.id })));
  if (r === 'save') return run(() => api('/api/expense/save', { id: e.id, amount: parse(amount.value) || 0, category: cat.value, note: note.value, date: date.value }));
  return null;
}
views.expenses = async () => {
  const list = await api('/api/expenses' + q(expenseState));
  const cats = [...new Set(list.map((e) => e.category).filter(Boolean))];
  return h('div', {},
    h('h2', {}, t('expenses'), h('span', { class: 'grow' }), h('button', { onclick: async () => { if (await expenseForm(null, cats)) route(); } }, '+ ' + t('add_expense'))),
    periodBar(expenseState, () => go('#/expenses')),
    h('div', { class: 'card bar' }, h('span', {}, t('total')), h('span', { class: 'grow' }), h('b', {}, money(list.reduce((a, e) => a + e.amount, 0)))),
    table([
      [t('date'), false, (e) => day(e.date)], [t('category'), false, (e) => e.category || '—'], [t('note'), false, (e) => e.note],
      [t('amount'), true, (e) => money(e.amount)],
    ], list, async (e) => { if (await expenseForm(e, cats)) route(); }));
};

// ------------------------------------------------------------------ appointments
const hm = (iso) => iso.slice(11, 16);
const statusTag = (st) => h('span', { class: 'tag' + (st === 'done' ? ' green' : st === 'booked' ? '' : ' red') }, t('st_' + st));

// Opens WhatsApp with the reminder (or confirmation) in a new tab. The tab is
// opened before the request so the browser does not block it.
async function sendWhatsApp(a, kind) {
  if (!a.phone) { toast(t('no_phone'), true); return; }
  const w = window.open('', '_blank');
  const r = await run(() => api('/api/appointment/message', { id: a.id, kind }));
  if (r && r.wa && w) w.location = r.wa; else if (w) w.close();
}

async function sendConfirmation(a) {
  const email = h('input', { type: 'email', value: a.email || '', style: 'width:100%' });
  const r = await modal(t('send_confirmation'), h('div', { class: 'form' },
    h('p', { class: 'muted wide' }, a.name + '  ·  ' + day(a.start) + '  ' + hm(a.start)),
    M.smtp ? field(t('email'), email, 'wide') : h('p', { class: 'muted wide' }, t('smtp_not_set'))),
  [[t('later'), null], ...(M.smtp ? [[t('email_smtp'), 'email', 'light']] : []), [t('whatsapp_chat'), 'wa']]);
  if (r === 'wa') await sendWhatsApp(a, 'confirm');
  if (r === 'email' && await run(() => api('/api/appointment/email', { id: a.id, to: email.value }))) toast(t('sent'));
}

async function appointmentForm(a, d, staff, customers, products) {
  const isNew = !a;
  a = a || { start: d + 'T' + (d === ymd(new Date()) ? String(Math.min(23, new Date().getHours() + 1)).padStart(2, '0') : '10') + ':00', minutes: M.duration };
  const who = h('select', {}, h('option', { value: '' }, '—'), customers.map((c) => h('option', { value: c.id }, c.name)));
  who.value = a.party || '';
  const name = h('input', { value: a.name || '' });
  const phone = h('input', { type: 'tel', value: a.phone || '' });
  const email = h('input', { type: 'email', value: a.email || '' });
  who.onchange = () => {
    const c = customers.find((x) => String(x.id) === who.value);
    if (c) { name.value = c.name; phone.value = c.phone || ''; email.value = c.email || ''; }
  };
  const date = h('input', { type: 'date', value: a.start.slice(0, 10) });
  const time = h('input', { type: 'time', value: hm(a.start) });
  const minutes = h('select', {}, [...new Set([15, 20, 30, 45, 60, 90, 120, 180, 240, a.minutes])].sort((x, y) => x - y)
    .map((m) => h('option', { value: m }, m + ' ' + t('minutes'))));
  minutes.value = a.minutes;
  const service = h('input', { value: a.service || '', list: 'services' });
  const st = h('select', {}, h('option', { value: '' }, t('no_staff')), staff.map((x) => h('option', { value: x.id }, x.name)));
  st.value = a.staff || '';
  const note = h('input', { value: a.note || '' });
  const r = await modal(isNew ? t('new_appointment') : t('appointment'), h('div', { class: 'form' },
    field(t('choose_customer'), who, 'wide'), field(t('customer_name'), name), field(t('phone'), phone), field(t('email'), email),
    field(t('date'), date), field(t('time'), time), field(t('duration'), minutes),
    field(t('service_name'), service), field(t('staff_member'), st), field(t('note'), note, 'wide'),
    h('datalist', { id: 'services' }, products.map((p) => h('option', { value: p.name })))),
  [[t('cancel'), null], [t('save'), 'save']]);
  if (r !== 'save') return null;
  const body = { id: a.id, start: date.value + 'T' + (time.value || '10:00'), minutes: Number(minutes.value), party: who.value || null,
    name: name.value, phone: phone.value, email: email.value, service: service.value, staff: st.value || null, note: note.value };
  let s = await run(() => api('/api/appointment/save', body));
  if (s && s.clash !== undefined) {
    if (!await confirmBox(t('staff_busy').replace('{staff}', s.clash))) return null;
    s = await run(() => api('/api/appointment/save', Object.assign(body, { force: true })));
  }
  if (!s || !s.id) return null;
  if (isNew) await sendConfirmation(Object.assign(body, { id: s.id, start: body.start }));
  return body.start.slice(0, 10);
}

async function appointmentActions(a, ctx) {
  const open = a.status === 'booked';
  const buttons = [[t('cancel'), null], [t('delete'), 'delete', 'danger'],
    ...['booked', 'done', 'cancelled', 'no_show'].filter((x) => x !== a.status).map((x) => [t('st_' + x), 'st:' + x, 'light']),
    [t('edit'), 'edit', 'light']];
  if (open) buttons.push([t('send_confirmation'), 'confirm', 'light'], [t('send_reminder'), 'remind']);
  const r = await modal(a.name, h('div', {},
    kv(t('date'), day(a.start) + '  ' + hm(a.start) + '  (' + a.minutes + ' ' + t('minutes') + ')'),
    a.phone ? kv(t('phone'), a.phone) : null, a.email ? kv(t('email'), a.email) : null,
    a.service ? kv(t('service_name'), a.service) : null, a.staffName ? kv(t('done_by'), a.staffName) : null,
    kv(t('status'), statusTag(a.status)), a.reminded ? kv(t('send_reminder'), t('reminded')) : null,
    a.note ? kv(t('note'), a.note) : null), buttons);
  if (!r) return;
  if (r === 'remind') await sendWhatsApp(a, 'remind');
  else if (r === 'confirm') await sendConfirmation(a);
  else if (r === 'edit') { const d = await appointmentForm(a, null, ctx.staff, ctx.customers, ctx.products); if (d) return go('#/appointments/' + d); }
  else if (r === 'delete') { if (!await confirmBox(t('confirm_delete')) || !await run(() => api('/api/appointment/delete', { id: a.id }))) return; }
  else if (r.startsWith('st:')) { if (!await run(() => api('/api/appointment/status', { id: a.id, status: r.slice(3) }))) return; }
  route();
}

views.appointments = async (arg) => {
  const today = ymd(new Date());
  const d = /^\d{4}-\d{2}-\d{2}$/.test(arg || '') ? arg : today;
  const shift = (n) => { const x = new Date(d + 'T00:00'); x.setDate(x.getDate() + n); return ymd(x); };
  const tomorrow = (() => { const x = new Date(); x.setDate(x.getDate() + 1); return ymd(x); })();
  const [list, staff, customers, products, next] = await Promise.all([api('/api/appointments?from=' + d + '&to=' + d), api('/api/staff'),
    api('/api/parties?kind=C'), api('/api/products'), d === today ? api('/api/appointments?from=' + tomorrow + '&to=' + tomorrow) : []]);
  const ctx = { staff, customers, products };
  const due = next.filter((a) => a.status === 'booked' && !a.reminded && a.phone).length;
  const pick = h('input', { type: 'date', value: d, onchange: () => go('#/appointments/' + pick.value) });
  return h('div', {},
    h('h2', {}, t('appointments'), h('span', { class: 'grow' }),
      h('button', { onclick: async () => { const nd = await appointmentForm(null, d, staff, customers, products); if (nd) go('#/appointments/' + nd); } }, '+ ' + t('new_appointment'))),
    h('div', { class: 'bar', style: 'margin-bottom:12px' },
      h('button', { class: 'light', onclick: () => go('#/appointments/' + shift(-1)) }, M.rtl ? '›' : '‹'), pick,
      h('button', { class: 'light', onclick: () => go('#/appointments/' + shift(1)) }, M.rtl ? '‹' : '›'),
      h('b', {}, new Date(d + 'T00:00').toLocaleDateString(M.lang, { weekday: 'long' })),
      d !== today ? h('button', { class: 'chip', onclick: () => go('#/appointments/' + today) }, t('today')) : null),
    due ? h('a', { class: 'card', style: 'display:block', href: '#/appointments/' + tomorrow }, '🔔 ' + t('remind_due').replace('{n}', due)) : null,
    list.length ? table([
      [t('time'), false, (a) => h('span', {}, h('b', {}, hm(a.start)), h('small', { class: 'muted' }, '  ' + a.minutes + ' ' + t('minutes')))],
      [t('customer'), false, (a) => h('span', { style: a.status === 'cancelled' || a.status === 'no_show' ? 'text-decoration:line-through' : null }, a.name)],
      [t('phone'), false, (a) => a.phone || '—'],
      [t('service_name'), false, (a) => a.service || '—'],
      [t('staff_member'), false, (a) => a.staffName || '—'],
      [t('status'), false, (a) => statusTag(a.status)],
      ['', true, (a) => a.status === 'booked' && a.phone ? h('button', { class: 'light', title: t('send_reminder'),
        onclick: async (e) => { e.stopPropagation(); await sendWhatsApp(a, 'remind'); route(); } }, (a.reminded ? '✓ ' : '') + 'WhatsApp') : null],
    ], list, (a) => appointmentActions(a, ctx)) : h('div', { class: 'empty' }, t('no_appointments')));
};

// ------------------------------------------------------------------ staff and commissions
async function staffForm(st) {
  st = st || {};
  const name = h('input', { value: st.name || '' });
  const phone = h('input', { type: 'tel', value: st.phone || '' });
  const pct = h('input', { inputmode: 'decimal', value: st.commission ? num(st.commission) : '' });
  const buttons = [[t('cancel'), null], [t('save'), 'save']];
  if (st.id) buttons.unshift([t('delete'), 'delete', 'danger']);
  const r = await modal(st.id ? st.name : t('add_staff'), h('div', { class: 'form' },
    field(t('name'), name), field(t('phone'), phone), field(t('commission_pct'), pct)), buttons);
  if (r === 'delete') return confirmBox(t('confirm_delete')).then((ok) => ok && run(() => api('/api/staff/delete', { id: st.id })));
  if (r === 'save') return run(() => api('/api/staff/save', { id: st.id, name: name.value, phone: phone.value, commission: parse(pct.value) || 0 }));
  return null;
}
views.staff = async () => {
  const list = await api('/api/staff');
  return h('div', {},
    h('h2', {}, t('staff'), h('span', { class: 'grow' }),
      h('a', { class: 'btn light', href: '#/commissions' }, t('commissions')),
      h('button', { onclick: async () => { if (await staffForm(null)) route(); } }, '+ ' + t('add_staff'))),
    list.length ? table([
      [t('name'), false, (s) => s.name], [t('phone'), false, (s) => s.phone || '—'], [t('commission_pct'), true, (s) => num(s.commission) + '%'],
    ], list, async (s) => { if (await staffForm(s)) route(); }) : h('div', { class: 'empty' }, t('no_staff_yet')));
};

const commissionState = {};
views.commissions = async () => {
  const list = await api('/api/commissions' + q(commissionState));
  const sum = (k) => list.reduce((a, r) => a + r[k], 0);
  return h('div', {},
    h('h2', {}, h('a', { href: '#/reports' }, back()), t('commissions')),
    periodBar(commissionState, () => go('#/commissions')),
    h('p', { class: 'muted' }, t('commissions_hint')),
    list.length ? h('div', {}, table([
      [t('staff_member'), false, (r) => r.name], [t('services_count'), true, (r) => num(r.services)],
      [t('net_sales'), true, (r) => money(r.net)], [t('commission'), true, (r) => h('b', {}, money(r.commission))],
    ], list), h('div', { class: 'card' }, kv(t('net_sales'), money(sum('net'))), kv(t('commission'), money(sum('commission')), 'b')))
      : h('div', { class: 'empty' }, t('no_commissions')));
};

// ------------------------------------------------------------------ reports
const reportState = {};
const reportTiles = () => [['financial_summary', '#2E7D32'], ['sales_report', '#1565C0'], ['product_profit', '#00897B'],
  ['tax_report', '#6A1B9A'], ['expense_report', '#D81B60'], ['purchase_report', '#EF6C00'], ['receivables', '#0288D1'],
  ['payables', '#6D4C41'], ['inventory_report', '#546E7A']].concat(M.bookings ? [['commissions', '#455A64']] : []);
const snapshotReports = ['receivables', 'payables', 'inventory_report'];
views.reports = async (kind) => {
  if (!kind) return h('div', {}, h('h2', {}, t('reports')),
    h('div', { class: 'tiles' }, reportTiles().map(([p, c]) =>
      h('a', { class: 'tile', href: p === 'commissions' ? '#/commissions' : '#/reports/' + p }, h('span', { style: 'background:' + c }), t(p)))));
  const snapshot = snapshotReports.includes(kind);
  const query = '?kind=' + kind + (snapshot ? '' : '&' + q(reportState).slice(1));
  const title = h('h2', {}, h('a', { href: '#/reports' }, back()), t(kind), h('span', { class: 'grow' }),
    h('a', { class: 'btn light', href: '/api/report/pdf' + query, target: '_blank' }, 'PDF'));
  const bar = snapshot ? null : periodBar(reportState, () => go('#/reports/' + kind));
  if (kind !== 'financial_summary') {
    const list = await api('/api/report/sections' + query);
    return h('div', {}, title, bar, list.map(([name, rows]) => h('div', { class: 'card' }, h('h3', {}, name),
      rows.length ? rows.map(([k, v]) => kv(k, v)) : h('p', { class: 'muted' }, t('nothing')))));
  }
  const r = await api('/api/report' + q(reportState));
  const section = (title, rows) => h('div', { class: 'card' }, h('h3', {}, title), rows.map(([k, v]) => kv(k, v)));
  return h('div', {}, title, bar,
    h('div', { class: 'stats' },
      h('div', { class: 'stat' }, h('small', {}, t('sales')), h('b', {}, money(r.sales))),
      h('div', { class: 'stat' + (r.net < 0 ? ' warn' : '') }, h('small', {}, t('net_profit')), h('b', {}, money(r.net)))),
    r.series.length > 1 ? h('div', { class: 'card' }, h('h3', {}, t(r.monthly ? 'sales_by_month' : 'sales_by_day')), chart(r.series, r.monthly)) : null,
    section(t('sales'), [[t('invoices_count'), r.count], [t('sales'), money(r.sales)], [t('discount'), money(r.discount)], [t('tax'), money(r.tax)],
      [t('revenue'), money(r.revenue)], [t('collected'), money(r.collected)]]),
    section(t('profit'), [[t('revenue'), money(r.revenue)], [t('cogs'), '- ' + money(r.cogs)], [t('gross_profit'), money(r.gross)],
      [t('expenses'), '- ' + money(r.expenses)], [t('net_profit'), money(r.net)]]),
    section(t('purchases'), [[t('purchases'), money(r.purchases)]]),
    section(t('balance'), [[t('receivable'), money(r.receivable)], [t('payable'), money(r.payable)], [t('stock_cost'), money(r.stockCost)], [t('stock_value'), money(r.stockValue)]]),
    r.top.length ? section(t('top_products'), r.top.map((x) => [x.name + ' (' + num(x.qty) + ')', money(x.total)])) : null,
    r.expenseByCategory.length ? section(t('expenses_by_cat'), r.expenseByCategory.map((x) => [x.name, money(x.total)])) : null);
};

// ------------------------------------------------------------------ settings
views.settings = async () => {
  const s = await api('/api/settings');
  const f = {};
  const inp = (k, attrs) => (f[k] = h('input', Object.assign({ value: s[k] || '' }, attrs || {})));
  f.tax_mode = h('select', {}, ['none', 'inclusive', 'exclusive'].map((m) => h('option', { value: m }, t('tax_' + m))));
  f.tax_mode.value = s.tax_mode || 'none';
  f.neg_stock = h('input', { type: 'checkbox', checked: (s.neg_stock || '1') === '1' });
  f.receipt_footer = h('textarea', { rows: 3 }, s.receipt_footer || '');
  return h('div', {},
    h('h2', {}, t('settings')),
    h('div', { class: 'card' },
      h('h3', {}, t('store')),
      h('div', { class: 'form' },
        field(t('store_name'), inp('store_name')), field(t('store_phone'), inp('store_phone')),
        field(t('store_address'), inp('store_address'), 'wide'), field(t('tax_number'), inp('tax_number')),
        field(t('currency'), inp('currency')), field(t('decimals'), inp('decimals', { inputmode: 'numeric' })),
        field(t('tax_mode'), f.tax_mode), field(t('tax_rate'), inp('tax_rate', { inputmode: 'decimal' })),
        field(t('service_default'), inp('service_pct', { inputmode: 'decimal' })), field(t('max_discount'), inp('max_discount', { inputmode: 'decimal' })),
        h('label', { class: 'c' }, f.neg_stock, t('neg_stock')),
        field(t('receipt_footer'), f.receipt_footer, 'wide')),
      h('div', { class: 'bar', style: 'margin-top:14px' }, h('span', { class: 'muted grow' }, t('web_settings_hint')),
        h('button', { onclick: async () => {
          const data = {};
          for (const [k, el] of Object.entries(f)) data[k] = el.type === 'checkbox' ? (el.checked ? '1' : '0') : el.value;
          if (await run(() => api('/api/settings', data))) {
            M = Object.assign(M, await api('/api/meta'));
            header();
            toast(t('saved'));
          }
        } }, t('save')))),
    h('div', { class: 'card' }, h('h3', {}, t('data')),
      h('div', { class: 'bar' }, h('a', { class: 'btn', href: '/api/backup' }, t('download_backup')),
        h('a', { class: 'btn light', href: '/api/products.xlsx' }, t('export_excel')),
        h('a', { class: 'btn light', href: '#/products' }, t('import_excel')))));
};

// ------------------------------------------------------------------ start
api('/api/home').then(showApp).catch((e) => { if (!(e instanceof SignIn)) showLogin(); });
</script>
</body>
</html>
''';
