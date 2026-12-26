// Runs LEDGER.cob through cobgl's JavaScript back end, and reads what it left in its
// LINKAGE SECTION: the accounts as GnuCOBOL lays them out, byte for byte, the journal and
// the control totals. Nothing here does arithmetic on money; the COBOL did it.
import { compile } from './cobgl/src/cobgl.js';

const ACCOUNT_BYTES = 40;           // PIC X(24), S9(4) COMP-5, then three S9(n)V99 COMP-5 and an S9(4)
let compiled = null;

/** `sources` is { ledger, books: { LEDGREC: text } }. The same text compiles once. */
export function build({ ledger, books }) {
  const key = ledger + '\0' + JSON.stringify(books);
  if (compiled?.key !== key) compiled = { key, ...compile(ledger, { target: 'js', file: 'LEDGER.cob', books }) };
  return compiled;
}

export function runNight(sources, night, tape = 240) {
  const { code } = build(sources), p = new Function(code)();
  p.L.NIGHT = night; p.L.TAPE_LENGTH = tape;
  const started = performance.now();
  p.RUN();
  const ms = performance.now() - started, L = p.L;
  const bytes = L.ACCOUNTS, view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  const accounts = Array.from({ length: 12 }, (_, i) => {
    const at = i * ACCOUNT_BYTES;
    return {
      no: i + 1,
      name: String.fromCharCode(...bytes.slice(at, at + 24)).trimEnd(),
      kind: view.getInt16(at + 24, true),
      limit: view.getInt32(at + 26, true),        // in cents, as the item holds it
      open: view.getInt32(at + 30, true),
      balance: view.getInt32(at + 34, true),
      bounces: view.getInt16(at + 38, true),
    };
  });
  const cents = v => Math.round(v * 100);       // L gives a decimal as a number; its cents are exact
  const journal = Array.from({ length: L.JOURNAL_LENGTH }, (_, i) => ({
    line: i + 1, phase: L.J_PHASE[i], kind: L.J_KIND[i], from: L.J_FROM[i], to: L.J_TO[i],
    amount: cents(L.J_AMOUNT[i]), rejected: L.J_REJECTED[i], fromAfter: cents(L.J_FROM_AFTER[i]), toAfter: cents(L.J_TO_AFTER[i]),
  }));
  const totals = Object.fromEntries(['TAPE_READ', 'POSTED_COUNT', 'REJECTED_COUNT', 'BALANCED'].map(k => [k, L[k]])
    .concat(['TAPE_HASH', 'REJECTED_SUM', 'OPENING_TOTAL', 'CLOSING_TOTAL', 'CUSTOMER_OPENING', 'CUSTOMER_CLOSING', 'DEPOSITS_IN',
      'WITHDRAWALS_OUT', 'FEES_CHARGED', 'INTEREST_CREDITED'].map(k => [k, cents(L[k])])));
  return { night, tape, ms, accounts, journal, totals };
}

/** Cents as COBOL would edit them for a report: -1,234.56 */
export function money(c) {
  const s = Math.abs(c).toString().padStart(3, '0');
  return (c < 0 ? '-' : '') + s.slice(0, -2).replace(/\B(?=(\d{3})+(?!\d))/g, ',') + '.' + s.slice(-2);
}

/** The lines that DRIVER.cob prints from GnuCOBOL, for comparing the two to the cent. */
export function report({ night, accounts, journal, totals }) {
  const n = c => (c < 0 ? '-' : '+') + String(Math.abs(c)).padStart(9, '0');
  const out = [`NIGHT ${String(night).padStart(9, '0')}`];
  for (const a of accounts) out.push(`ACCT ${String(a.no).padStart(2, '0')} ${a.name.padEnd(24)} ${n(a.open)} ${n(a.balance)} ${String(a.bounces).padStart(4, '0')}`);
  for (const j of journal) out.push(`J ${String(j.line).padStart(3, '0')} ${j.phase} ${j.kind} ${String(j.from).padStart(2, '0')} ${String(j.to).padStart(2, '0')} ${n(j.amount)} ${j.rejected} ${n(j.fromAfter)} ${n(j.toAfter)}`);
  for (const [k, v] of Object.entries(totals)) out.push(`T ${k.replaceAll('_', '-').padEnd(18)} ${n(v)}`);
  return out.join('\n') + '\n';
}
