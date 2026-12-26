// node tools/run-js.mjs NIGHT [TAPE]: the batch through cobgl's JavaScript back end,
// printed in the same lines as tools/DRIVER.cob prints GnuCOBOL's run.
import fs from 'node:fs';
import { runNight, report } from '../site/batch.js';
const read = f => fs.readFileSync(new URL(`../cobol/${f}`, import.meta.url), 'utf8');
const src = { ledger: read('LEDGER.cob'), books: { LEDGREC: read('LEDGREC.cpy') } };
for (const night of process.argv.slice(2).length ? process.argv.slice(2) : ['7'])
  process.stdout.write(report(runNight(src, Number(night), 240)));
