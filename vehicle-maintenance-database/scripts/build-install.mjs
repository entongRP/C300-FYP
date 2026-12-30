// Builds INSTALL.sql by joining every migration and the seed data into one file.
// Run it with "npm run build:install" after adding a migration.
import { readFile, readdir, writeFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
// Filenames start with a timestamp, so sorting them gives the order to apply them in.
const files = (await readdir(path.join(root, 'supabase/migrations')))
  .filter((x) => x.endsWith('.sql'))
  .sort();

let sql =
  '-- GENERATED: run npm run build:install after adding migrations.\n-- NEW SUPABASE PROJECTS ONLY. Apply this whole file in one SQL Editor run.\n-- For an existing application database, review and apply individual migrations.\n\nbegin;\n';

// Remove each file's own begin/commit, so the whole installer is a single transaction.
for (const name of [...files, '../seed.sql']) {
  const text = await readFile(path.join(root, 'supabase/migrations', name), 'utf8');
  sql +=
    '\n-- SOURCE: ' +
    name +
    '\n' +
    text.replace(/^begin;\r?\n/im, '').replace(/^commit;\s*$/im, '') +
    '\n';
}
sql += '\ncommit;\n';

await writeFile(path.join(root, 'INSTALL.sql'), sql);
console.log('Built INSTALL.sql from ' + files.length + ' migrations and reference seed.');
