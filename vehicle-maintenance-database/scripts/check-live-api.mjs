// Checks that the live API is reachable and refuses anonymous access.
// Read-only endpoint checks; never print keys or response bodies.
// Needs a .env file with the project URL and publishable key.
import { readFile, writeFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

// Read KEY=value lines from .env, skipping blank lines and comments.
const env = Object.fromEntries(
  (await readFile(path.join(root, '.env'), 'utf8'))
    .split(/\r?\n/)
    .filter((x) => x && !x.startsWith('#'))
    .map((line) => {
      const i = line.indexOf('=');
      return [line.slice(0, i), line.slice(i + 1)];
    }),
);
const headers = { apikey: env.SUPABASE_PUBLISHABLE_KEY, 'Content-Type': 'application/json' };

// Each check: name, endpoint, method and the HTTP statuses that count as a pass.
const checks = [];
for (const [name, endpoint, method, allowed] of [
  ['Auth settings endpoint is reachable', '/auth/v1/settings', 'GET', [200]],
  ['Anonymous vehicle data is denied', '/rest/v1/vehicles?select=id', 'GET', [401, 403]],
  ['Anonymous workshop metrics RPC is denied', '/rest/v1/rpc/workshop_metrics', 'POST', [401, 403]],
]) {
  const response = await fetch(env.SUPABASE_URL + endpoint, {
    headers,
    method,
    ...(method === 'POST' ? { body: '{}' } : {}),
    signal: AbortSignal.timeout(20000),
  });
  const passed = allowed.includes(response.status);
  checks.push({ name, status: response.status, result: passed ? 'PASS' : 'FAIL' });
  console.log((passed ? 'PASS ' : 'FAIL ') + name + ' (HTTP ' + response.status + ')');
  await response.arrayBuffer(); // finish reading the response without printing it
}

await writeFile(
  path.join(root, 'docs/LIVE_API_CHECKS.json'),
  JSON.stringify(
    { project_url: env.SUPABASE_URL, run_at: new Date().toISOString(), checks },
    null,
    2,
  ),
);

// A non-zero exit code tells the calling script that a check failed.
if (checks.some((x) => x.result === 'FAIL')) process.exitCode = 1;
