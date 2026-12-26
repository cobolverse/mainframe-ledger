// node tools/check.mjs _site [_shots]
//
// Opens the built page in Chrome, with WebGL 2 on SwiftShader, at desktop and at phone size,
// and runs a night through to the end. It fails unless the shaders compile, particles reach
// the screen, every journal line is printed, the night is in balance, and the page's run
// matches GnuCOBOL's line for line. It also changes the COBOL as a reader would, once to
// raise a fee and once to break it. Screenshots go in _shots.
import { createServer } from 'node:http';
import { createRequire } from 'node:module';
import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';

const site = path.resolve(process.argv[2] || '_site'), shots = path.resolve(process.argv[3] || '_shots');
fs.mkdirSync(shots, { recursive: true });
const require = createRequire(path.join(process.cwd(), 'package.json'));
let chromium, options = {};
try { ({ chromium } = require('playwright')); } catch { ({ chromium } = require('playwright-core')); options = { channel: 'chrome' }; }

const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.woff2': 'font/woff2', '.cob': 'text/plain', '.cpy': 'text/plain' };
const server = createServer((q, res) => {
  const file = path.join(site, decodeURIComponent(new URL(q.url, 'http://x').pathname).replace(/\/$/, '/index.html'));
  if (!file.startsWith(site) || !fs.existsSync(file)) return res.writeHead(404).end();
  res.writeHead(200, { 'content-type': TYPES[path.extname(file)] ?? 'application/octet-stream' }).end(fs.readFileSync(file));
}).listen(0);
const base = `http://localhost:${server.address().port}`;
const browser = await chromium.launch({ ...options, args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
let failed = false;

async function night(name, viewport, n) {
  const page = await browser.newPage({ viewport, deviceScaleFactor: 1 });
  const errors = [];
  page.on('pageerror', (e) => errors.push(e.message));
  page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()); });
  try { return await play(page, errors, name, n); } catch (e) {
    // What the page was doing when it went wrong.
    const state = await page.evaluate(() => ({ t: window.ledger?.t, ran: !!window.ledger?.run, shaderError: window.ledger?.shaderError ?? null })).catch(() => null);
    await page.screenshot({ path: path.join(shots, `${name}-failed.png`) }).catch(() => {});
    throw new Error(`${name}: ${e.message}\n  page: ${JSON.stringify(state)}\n  errors: ${JSON.stringify(errors)}`);
  }
}

async function play(page, errors, name, n) {
  // SwiftShader draws a frame in a fraction of a second at best, so the night runs faster here.
  await page.goto(`${base}/?speed=4#night=${n}`);
  await page.waitForFunction(() => window.ledger?.run);
  const state = await page.evaluate(() => ({ shaderError: window.ledger.shaderError, gpu: !!window.ledger.stage, lines: window.ledger.run.journal.length }));
  assert.equal(state.shaderError, null, `${name}: a shader didn't compile: ${JSON.stringify(state.shaderError)}`);
  assert.ok(state.gpu, `${name}: no WebGL 2`);
  // Let the tape run at its own speed for a while, so there are particles on the way.
  const started = Date.now();
  await page.waitForFunction(() => window.ledger.t > 9, null, { timeout: 180000 });
  const frames = await page.evaluate(() => window.ledger.frames);
  console.log(`${name}: ${frames} frames in ${((Date.now() - started) / 1000).toFixed(1)} s on SwiftShader`);
  const lit = await page.evaluate(() => {
    const d = window.ledger.stage.read('TRAIL'); let sum = 0, on = 0;
    for (let i = 0; i < d.length; i += 4) { const v = d[i] + d[i + 1] + d[i + 2]; sum += v; if (v > 0.05) on++; }
    return { sum, on };
  });
  assert.ok(lit.on > 200, `${name}: hardly any particles in the TRAIL picture (${lit.on} pixels lit)`);
  await page.screenshot({ path: path.join(shots, `${name}-posting.png`) });
  // Then hurry to the end of the night.
  await page.click('[data-speed="10"]');
  await page.waitForSelector('#proof[data-match]', { timeout: 120000 });
  const done = await page.evaluate(() => ({
    verdict: document.querySelector('.verdict').textContent,
    proof: document.querySelector('#proof').textContent,
    match: document.querySelector('#proof').dataset.match,
    printed: document.querySelectorAll('#listing .row:not(.note)').length,
    balances: [...document.querySelectorAll('.label .money')].map((e) => e.textContent),
    want: window.ledger.run.accounts.map((a) => a.balance),
    phase: document.querySelector('#phases li.now')?.dataset.phase,
  }));
  assert.equal(done.verdict, 'IN BALANCE TO THE CENT', `${name}: ${done.verdict}`);
  assert.equal(done.match, 'true', `${name}: ${done.proof}`);
  assert.equal(done.printed, state.lines, `${name}: printed ${done.printed} of ${state.lines} journal lines`);
  // What the labels say is what LEDGER.cob left in its accounts, to the cent.
  const cents = (s) => Number(s.replace(/[,.]/g, ''));
  assert.deepEqual(done.balances.map(cents), done.want, `${name}: the labels aren't the closing balances`);
  await page.waitForTimeout(1500);
  await page.screenshot({ path: path.join(shots, `${name}-balanced.png`), fullPage: true });
  assert.deepEqual(errors, [], `${name}: errors in the page`);
  console.log(`${name}: night ${n}, ${state.lines} lines, ${lit.on} pixels of particles mid-tape. ${done.proof}`);
  return page;
}

try {
  const page = await night('desktop', { width: 1440, height: 900 }, 7);
  // A reader raises the bounce fee. The night still balances, and the page says GnuCOBOL's run no longer applies.
  await page.click('#show-cobol');
  const area = page.locator('#source');
  const good = await area.inputValue();
  await area.fill(good.replace('BOUNCE-FEE           VALUE 35.00.', 'BOUNCE-FEE           VALUE 36.50.'));
  await page.waitForFunction(() => document.querySelector('#proof')?.textContent.includes('You changed the COBOL'), null, { timeout: 120000 });
  assert.equal(await page.locator('.verdict').textContent(), 'IN BALANCE TO THE CENT');
  // And then breaks it: the page says where, and the night on screen stays.
  await area.fill(good.replace('GOBACK.', 'GO TO NIGHTLY-BATCH.'));
  await page.waitForSelector('#said.bad');
  assert.match(await page.locator('#said').textContent(), /^LEDGER\.cob, line \d+: /);
  await page.screenshot({ path: path.join(shots, 'desktop-cobol.png'), fullPage: true });
  await page.close();
  await (await night('phone', { width: 390, height: 844 }, 200)).close();
} catch (e) {
  failed = true;
  console.error(e.message);
} finally {
  if (process.env.SHOTS_TO_LOG) {
    const p = await browser.newPage();
    for (const f of fs.readdirSync(shots).filter((f) => f.endsWith('.png'))) {
      await p.goto(`data:text/html,<body style="margin:0">`);
      await p.setContent(`<img src="data:image/png;base64,${fs.readFileSync(path.join(shots, f)).toString('base64')}">`);
      const img = p.locator('img'); await img.waitFor();
      const jpg = await img.screenshot({ type: 'jpeg', quality: 62 });
      const b = jpg.toString('base64');
      for (let i = 0; i < b.length; i += 4000) console.log(`SHOT ${f} ${b.slice(i, i + 4000)}`);
    }
  }
  await browser.close();
  server.close();
}
process.exit(failed ? 1 : 0);
