// Mainframe Ledger: PIC 9 SAVINGS & TRUST's nightly batch, and a picture of it.
//
// LEDGER.cob does the banking, through cobgl's JavaScript back end (batch.js). This file
// only schedules what the batch did, so that each journal line leaves its account at a
// moment of the night, and hands that schedule to four COBOL shaders on the cobgl stage:
// FADE dims last frame's trails, FLOW and SPARK draw the particles, and VAULT draws the
// accounts and the trails. Every amount on the page is one LEDGER.cob worked out; this
// file never adds up money.
import { createStage } from './cobgl/src/stage.js';
import { runNight, report, money } from './batch.js';

const $ = (s) => document.querySelector(s);
const read = async (f) => { const r = await fetch(f); if (!r.ok) throw new Error(`${f}: ${r.status}`); return r.text(); };

const FILES = {
  'LEDGER.cob': 'cobol/LEDGER.cob', 'LEDGREC.cpy': 'cobol/LEDGREC.cpy',
  'FLOW.cob': 'cobol/gpu/FLOW.cob', 'SPARK.cob': 'cobol/gpu/SPARK.cob', 'FADE.cob': 'cobol/gpu/FADE.cob', 'VAULT.cob': 'cobol/gpu/VAULT.cob',
};
const files = Object.fromEntries(await Promise.all(Object.entries(FILES).map(async ([n, f]) => [n, await read(f)])));
const original = { ...files };
const proofs = await fetch('data/gnucobol.json').then((r) => (r.ok ? r.json() : null)).catch(() => null);
const site = await fetch('data/site.json').then((r) => (r.ok ? r.json() : null)).catch(() => null);
if (site?.cobgl) $('[data-cobgl]').textContent = `(${site.cobgl.slice(0, 7)})`;

const PER_LINE = 48, LONGEST = 400, TAPE = 240;
const KIND_CODE = { 1: 'DEP', 2: 'WDL', 3: 'TRF', 4: 'BIL', 5: 'PAY', 6: 'NSF', 7: 'LBF', 8: 'ODI', 9: 'INT' };
const KIND_NAME = { 1: 'deposit', 2: 'withdrawal', 3: 'transfer', 4: 'bill paid', 5: 'paycheck', 6: 'bounce fee', 7: 'low-balance fee', 8: 'overdraft interest', 9: 'savings interest' };
const PHASE_NAME = { 1: 'OPEN THE BOOKS', 2: 'PAYROLL', 3: 'POST THE TAPE', 4: 'FEES', 5: 'INTEREST', 6: 'RECONCILE' };
const GAP = { 2: 0.45, 3: 0.11, 4: 0.32, 5: 0.32 };
const params = new URLSearchParams(location.search);

/* ---- the stage */
const canvas = $('#screen');
let stage = null;
try { stage = createStage(canvas, { pixelRatio: Math.min(devicePixelRatio || 1, 1.5) }); }
catch (e) { const p = $('#no-gpu'); p.hidden = false; p.textContent = `${e.message} The batch still runs, and its printout is on the right.`; }
const passes = () => [
  { name: 'FADE', pixel: files['FADE.cob'], file: 'FADE.cob', to: 'TRAIL' },
  { name: 'FLOW', vertex: files['FLOW.cob'], vertexFile: 'FLOW.cob', pixel: files['SPARK.cob'], file: 'SPARK.cob', to: 'TRAIL', mode: 'points', count: LONGEST * PER_LINE, blend: 'add' },
  { name: 'VAULT', pixel: files['VAULT.cob'], file: 'VAULT.cob' },
];
let shaderError = null;
function editStage() {
  if (!stage) return null;
  const r = stage.edit(passes());
  shaderError = r.ok ? null : r.error;
  return r;
}
const dial = (name, fallback) => stage?.dials.find((d) => d.name === name)?.value ?? fallback;

/* ---- where the accounts sit: vault space, where the height of the screen goes from -1 to 1 */
function layout(aspect) {
  const rx = Math.min(aspect * (aspect < 1 ? 0.7 : 0.8), 1.35), ry = aspect < 1 ? 0.72 : 0.76, at = (deg, r = 1) => [Math.cos(deg * Math.PI / 180) * rx * r, Math.sin(deg * Math.PI / 180) * ry * r];
  return [
    [0, 0.06], [-0.3, -0.32], [0.3, -0.32],                 // the vault, fee income, interest paid
    at(118), at(62),                                          // the two businesses
    at(160), at(196), at(232), at(270), at(308), at(344), at(20), // the customers
  ];
}

/* ---- one night */
let night = 1, run = null, plan = null, t = 0, speed = Number(params.get('speed')) || 1, paused = false, lastMs = null;
let view = null, frames = 0;           // what the page shows of the night so far

function sources() { return { ledger: files['LEDGER.cob'], books: { LEDGREC: files['LEDGREC.cpy'] } }; }

function schedule(journal) {
  let at = 1.4, phase = 1;
  const phaseAt = { 1: 0 };
  const lines = journal.map((j) => {
    if (j.phase !== phase) { at += 1.1; phase = j.phase; phaseAt[phase] = at; }
    const line = { ...j, at };
    at += GAP[j.phase] ?? 0.3;
    return line;
  });
  phaseAt[6] = at + dial('TRAVEL', 1.4) + 0.8;
  return { lines, phaseAt, end: phaseAt[6] + 0.6 };
}

function startNight(n) {
  night = Math.max(1, Math.min(30268, Math.trunc(n) || 1));
  $('#night').value = night;
  document.querySelectorAll('[data-night-label]').forEach((e) => { e.textContent = `night ${night}`; });
  history.replaceState(null, '', `#night=${night}`);
  try { run = runNight(sources(), night, TAPE); }
  catch (e) { showSaid(e, 'LEDGER.cob'); return; }
  plan = schedule(run.journal);
  t = 0; lastMs = null;
  view = { departed: 0, landed: 0, shown: run.accounts.map((a) => ({ balance: a.open, line: 0 })), phase: 0, printed: 1, totals: false };
  $('#listing').replaceChildren(); $('#totals').hidden = true; $('#totals').replaceChildren();
  buildLabels();
  printPhase(1);
  printNote(`JOB LEDGER  NIGHT ${String(night).padStart(5, '0')}  TAPE ${run.totals.TAPE_READ} LINES`);
  run.accounts.forEach((a) => printNote(`${String(a.no).padStart(2, '0')} ${a.name.padEnd(20)} ${money(a.open).padStart(12)}`, 'note opening'));
}

/* ---- the printout */
const listing = $('#listing');
let stick = true;
listing.addEventListener('scroll', () => { stick = listing.scrollTop + listing.clientHeight >= listing.scrollHeight - 30; });
function add(el) { listing.append(el); if (stick) listing.scrollTop = listing.scrollHeight; }
function printPhase(p) {
  const el = document.createElement('div');
  el.className = 'phase'; el.textContent = `PHASE ${p}  ${PHASE_NAME[p]}`;
  add(el);
}
function printNote(text, cls = 'note') {
  const el = document.createElement('div');
  el.className = `row ${cls}`; el.innerHTML = `<span></span><span></span><span></span><span></span>`;
  el.firstChild.style.gridColumn = '1 / 5'; el.firstChild.textContent = text;
  add(el);
}
const short = (a) => run.accounts[a - 1].name.replace(/^[A-Z]\. /, '').replace(' AND ', ' & ').split(' ')[0];
function printLine(j) {
  const el = document.createElement('div');
  el.className = `row${j.rejected ? ' rejected' : ''}`;
  const from = run.accounts[j.from - 1].name, to = run.accounts[j.to - 1].name;
  el.title = `${KIND_NAME[j.kind]}: ${from} to ${to}${j.rejected ? ', rejected: not enough money' : ''}. After it: ${from} ${money(j.fromAfter)}, ${to} ${money(j.toAfter)}`;
  for (const [cls, text] of [['no', String(j.line).padStart(4, '0')], ['kind', KIND_CODE[j.kind]], ['who', `${short(j.from)} → ${short(j.to)}`], ['amt', money(j.amount)]]) {
    const s = document.createElement('span'); s.className = cls; s.textContent = text; el.append(s);
  }
  add(el);
}
function printTotals() {
  const T = run.totals, box = $('#totals');
  const rows = [
    ['Bank, opening', T.OPENING_TOTAL], ['Bank, closing', T.CLOSING_TOTAL], null,
    ['Customers, opening', T.CUSTOMER_OPENING], ['+ deposits', T.DEPOSITS_IN], ['+ interest', T.INTEREST_CREDITED],
    ['− withdrawals', T.WITHDRAWALS_OUT], ['− fees', T.FEES_CHARGED], ['Customers, closing', T.CUSTOMER_CLOSING], null,
    ['Tape: lines read', T.TAPE_READ, true], ['Postings made', T.POSTED_COUNT, true], ['Rejected', `${T.REJECTED_COUNT} · ${money(T.REJECTED_SUM)}`, true],
    ['Tape hash total', T.TAPE_HASH],
  ];
  const table = document.createElement('table');
  let rule = false;
  for (const r of rows) {
    if (!r) { rule = true; continue; }
    const tr = table.insertRow(); if (rule) tr.className = 'rule'; rule = false;
    tr.insertCell().textContent = r[0];
    tr.insertCell().textContent = r[2] ? String(r[1]) : money(r[1]);
  }
  const verdict = document.createElement('p');
  verdict.className = `verdict ${T.BALANCED ? 'ok' : 'bad'}`;
  verdict.textContent = T.BALANCED ? 'IN BALANCE TO THE CENT' : 'OUT OF BALANCE';
  const proof = document.createElement('p');
  proof.className = 'proof';
  proof.id = 'proof';
  box.replaceChildren(table, verdict, proof);
  box.hidden = false;
  prove(proof);
}
async function prove(el) {
  const edited = files['LEDGER.cob'] !== original['LEDGER.cob'] || files['LEDGREC.cpy'] !== original['LEDGREC.cpy'];
  const want = proofs?.nights?.[night];
  if (edited) { el.textContent = 'You changed the COBOL, so GnuCOBOL\'s run of the original says nothing about this one.'; return; }
  if (!want || !crypto.subtle) { el.textContent = 'This build has no GnuCOBOL run of this night to compare with.'; return; }
  const text = report(run), bytes = new TextEncoder().encode(text);
  const got = [...new Uint8Array(await crypto.subtle.digest('SHA-256', bytes))].map((b) => b.toString(16).padStart(2, '0')).join('');
  const lines = text.trimEnd().split('\n').length;
  el.dataset.match = String(got === want);
  el.className = `proof${got === want ? ' ok' : ''}`;
  el.textContent = got === want
    ? `${proofs.gnucobol} ran this night too and printed the same ${lines} lines, every balance to the cent.`
    : `${proofs.gnucobol} printed something different for this night. That's a bug in cobgl or here.`;
}

/* ---- labels over the rings */
const labels = $('#labels');
let labelEls = [];
function buildLabels() {
  labelEls = run.accounts.map((a) => {
    const el = document.createElement('div');
    el.className = `label${a.kind === 9 ? ' books' : ''}`;
    el.innerHTML = '<div class="name"></div><div class="money"></div>';
    el.firstChild.textContent = a.name;
    labels.append(el);
    return el;
  });
  labels.replaceChildren(...labelEls);
}

/* ---- each frame */
function radius(a, balance) {
  if (a.no === 1) return 0.15;
  const scale = a.kind === 9 ? 2500 : 30000, base = a.kind === 9 ? 0.045 : 0.04, grow = a.kind === 9 ? 0.04 : 0.065;
  return base + grow * Math.sqrt(Math.min(Math.abs(balance), scale) / scale);
}
function advance() {
  const travel = dial('TRAVEL', 1.4), lines = plan.lines;
  while (view.departed < lines.length && lines[view.departed].at <= t) {
    const j = lines[view.departed++];
    view.phase = j.phase;
    touch(j.from, j.line, j.fromAfter);
  }
  while (view.landed < view.departed && lines[view.landed].at + travel <= t) {
    const j = lines[view.landed++];
    touch(j.to, j.line, j.toAfter);
    if (j.rejected) labelEls[j.from - 1].classList.remove('flash'), void labelEls[j.from - 1].offsetWidth, labelEls[j.from - 1].classList.add('flash');
    if (j.phase !== view.printed) { view.printed = j.phase; printPhase(j.phase); }
    printLine(j);
  }
  if (!view.totals && t >= plan.phaseAt[6]) {
    view.totals = true; view.phase = 6; printPhase(6); printTotals();
    stick = true; listing.scrollTop = listing.scrollHeight;
  }
  const phase = view.totals ? 6 : Math.max(1, view.phase);
  document.querySelectorAll('#phases li').forEach((li) => {
    const p = Number(li.dataset.phase);
    li.className = p < phase || (p === 6 && view.totals && t > plan.end) ? 'done' : p === phase ? 'now' : '';
  });
  const secs = Math.floor(23 * 3600 + t * 45), hh = Math.floor(secs / 3600) % 24, mm = Math.floor(secs / 60) % 60, ss = secs % 60;
  $('#clock').textContent = [hh, mm, ss].map((v) => String(v).padStart(2, '0')).join(':');
}
function touch(account, line, balance) {
  const s = view.shown[account - 1];
  if (line > s.line) { s.line = line; s.balance = balance; }
}
function heat() {
  const travel = dial('TRAVEL', 1.4), h = new Array(12).fill(0), bounce = new Array(12).fill(0), lines = plan.lines;
  for (let i = Math.max(0, view.departed - 60); i < view.departed; i++) {
    const j = lines[i], left = t - j.at, came = t - j.at - travel;
    if (left >= 0 && left < 3) h[j.from - 1] += Math.exp(-left * 2.2) * 0.6;
    if (came >= 0 && came < 3 && !j.rejected) h[j.to - 1] += Math.exp(-came * 2.2);
    if (j.rejected && came >= 0 && came < 2) bounce[j.from - 1] += Math.exp(-came * 3) * 0.7;
  }
  return { h: h.map((v) => Math.min(1.5, v)), bounce };
}
function values() {
  const rect = canvas.getBoundingClientRect(), aspect = rect.width / Math.max(1, rect.height), spots = layout(aspect), { h, bounce } = heat();
  const SPOTS = [], LOOKS_ = [];
  run.accounts.forEach((a, i) => {
    const b = view.shown[i].balance;
    SPOTS.push(spots[i][0], spots[i][1], radius(a, b), h[i]);
    LOOKS_.push(a.kind, b < 0 && a.kind !== 9 ? 1 : 0, bounce[i]);
  });
  const FLOWS = [], LOOKS = [];
  for (const j of plan.lines) {
    FLOWS.push(j.from, j.to, j.at, Math.max(0, Math.min(1, Math.log10(Math.max(1, j.amount)) / 6)));
    LOOKS.push(j.kind, j.rejected);
  }
  return { CLOCK: t, SPOTS, 'SPOT-LOOKS': LOOKS_, FLOWS, LOOKS, spots, rect };
}
function placeLabels(spots, rect) {
  run.accounts.forEach((a, i) => {
    const el = labelEls[i], s = view.shown[i], r = radius(a, s.balance);
    const x = (spots[i][0] * rect.height + rect.width) / 2, y = (rect.height - (spots[i][1] - r - 0.015) * rect.height) / 2;
    const half = el.offsetWidth / 2 + 4;
    el.style.left = `${Math.max(half, Math.min(rect.width - half, x)).toFixed(1)}px`; el.style.top = `${Math.min(rect.height - 34, y).toFixed(1)}px`;
    const text = money(s.balance);
    if (el.lastChild.textContent !== text) el.lastChild.textContent = text;
    el.classList.toggle('overdrawn', s.balance < 0 && a.kind !== 9);
  });
}
function tick(ms) {
  if (run) {
    if (lastMs !== null && !paused) t += Math.min(0.25, (ms - lastMs) / 1000) * speed;
    frames++;
    lastMs = ms;
    advance();
    const v = values();
    placeLabels(v.spots, v.rect);
    if (stage && !shaderError) stage.frame({ CLOCK: v.CLOCK, SPOTS: v.SPOTS, 'SPOT-LOOKS': v['SPOT-LOOKS'], FLOWS: v.FLOWS, LOOKS: v.LOOKS });
  }
  requestAnimationFrame(tick);
}

/* ---- controls */
$('#controls').addEventListener('submit', (e) => { e.preventDefault(); startNight(Number($('#night').value)); });
document.querySelectorAll('[data-speed]').forEach((b) => b.addEventListener('click', () => {
  speed = Number(b.dataset.speed);
  document.querySelectorAll('[data-speed]').forEach((o) => o.setAttribute('aria-pressed', String(o === b)));
}));
$('#pause').addEventListener('click', (e) => { paused = !paused; e.currentTarget.setAttribute('aria-pressed', String(paused)); e.currentTarget.textContent = paused ? 'Resume' : 'Pause'; });

/* ---- the COBOL, to read and to change */
const said = $('#said'), area = $('#source'), tabs = $('#tabs');
let open = 'LEDGER.cob', wait = 0;
for (const name of Object.keys(files)) {
  const b = document.createElement('button');
  b.type = 'button'; b.role = 'tab'; b.textContent = name; b.dataset.file = name;
  b.addEventListener('click', () => pick(name));
  tabs.append(b);
}
function pick(name) {
  open = name; area.value = files[name];
  tabs.querySelectorAll('button').forEach((b) => b.setAttribute('aria-selected', String(b.dataset.file === name)));
  showSaid(null);
}
function showSaid(error, file) {
  if (!error) {
    said.className = 'said';
    said.textContent = shaderError ? `${shaderError.file}, line ${shaderError.line}: ${shaderError.message}` : open.startsWith('LEDGER') || open === 'LEDGREC.cpy'
      ? `Runs on cobgl's JavaScript back end${run ? `: the batch took ${run.ms.toFixed(1)} ms` : ''}.` : 'Compiled to GLSL, and running on your GPU.';
    if (shaderError) said.className = 'said bad';
    return;
  }
  said.className = 'said bad';
  said.textContent = error.line ? `${error.file || file}, line ${error.line}: ${error.message}` : error.message;
}
area.addEventListener('input', () => {
  files[open] = area.value;
  clearTimeout(wait);
  wait = setTimeout(() => {
    if (open === 'LEDGER.cob' || open === 'LEDGREC.cpy') {
      try { runNight(sources(), night, TAPE); } catch (e) { showSaid(e, open); return; }
      startNight(night);
    } else editStage();
    showSaid(null);
  }, 350);
});
$('#show-cobol').addEventListener('click', (e) => {
  const box = $('#cobol'), show = box.hidden;
  box.hidden = !show; e.currentTarget.setAttribute('aria-expanded', String(show));
  if (show) { pick(open); box.scrollIntoView({ behavior: 'smooth', block: 'start' }); }
});

/* ---- go */
editStage();
const fromHash = Number((location.hash.match(/night=(\d+)/) ?? [])[1]);
const today = new Date(), dayOfYear = Math.floor((today - new Date(today.getFullYear(), 0, 0)) / 864e5);
startNight(fromHash || Number(params.get('night')) || dayOfYear);
if (shaderError) showSaid(null);
requestAnimationFrame(tick);
// For the page's own checks: what ran, and how far the night has got.
window.ledger = { get run() { return run; }, get t() { return t; }, get frames() { return frames; }, get plan() { return plan; }, get shaderError() { return shaderError; }, stage };
