// Builds START-HERE.html, the setup guide with a searchable table reference.
// Run it with "npm run build", which first creates the installer and test results it reads.
import { readFile, writeFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

// Input files, all created by the earlier build steps.
const dictionary = await readFile(path.join(root, 'docs/DATA_DICTIONARY.md'), 'utf8');
const installer = await readFile(path.join(root, 'INSTALL.sql'), 'utf8');
const validation = JSON.parse(await readFile(path.join(root, 'test-results.json'), 'utf8'));
const pass = validation.checks.filter((x) => x.status === 'PASS').length;

// Escapes text before it is placed in the HTML.
const esc = (s) =>
  s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

// Read each "## table" section of the data dictionary into { name, rows }.
const tables = dictionary
  .split('\n## ')
  .slice(1)
  .map((section) => {
    const [name, ...lines] = section.split('\n');
    const rows = lines
      .filter((x) => x.startsWith('| ') && !x.startsWith('| Column'))
      .map((line) =>
        line
          .split('|')
          .slice(1, -1)
          .map((x) => x.trim()),
      );
    return { name, rows };
  });

// One expandable, searchable card per table or view.
const cards = tables
  .map(
    (t) =>
      `<details class="entity" data-search="${esc(t.name + ' ' + t.rows.map((x) => x[0]).join(' '))}"><summary><code>${esc(t.name)}</code><span>${t.rows.length} columns</span></summary><div class="scroll"><table><thead><tr><th>Column</th><th>Type</th><th>Nullable</th><th>Default</th></tr></thead><tbody>${t.rows.map((row) => '<tr>' + row.map((x) => '<td>' + esc(x) + '</td>').join('') + '</tr>').join('')}</tbody></table></div></details>`,
  )
  .join('\n');

const html = `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>FYP database · Start here</title><style>
:root{color-scheme:light;--ink:#17312b;--muted:#566d64;--green:#166448;--line:#dce6df;--paper:#f5f8f4}*{box-sizing:border-box}body{margin:0;background:var(--paper);font:16px/1.6 system-ui,sans-serif;color:var(--ink)}header{background:#103e30;color:white;padding:46px max(24px,calc((100vw - 1100px)/2))}header p{max-width:730px;color:#d5e9dd}h1{font-size:clamp(30px,5vw,48px);line-height:1.15;letter-spacing:-1.5px;margin:12px 0}h2{line-height:1.25;font-size:27px;margin:0 0 18px}h3{font-size:18px}a{color:var(--green);text-underline-offset:3px}header a{color:#d5e9dd}main{max-width:1148px;margin:auto;padding:30px 24px 64px}.eyebrow{font-size:12px;letter-spacing:2px;text-transform:uppercase}.stats{display:flex;flex-wrap:wrap;gap:12px;margin:26px 0 0}.stat{padding:12px 20px;border:1px solid #628976;border-radius:10px}.stat strong{font-size:25px;display:block}.stat span{font-size:13px;color:#d5e9dd}.panel{background:white;border:1px solid var(--line);border-radius:14px;padding:28px;margin-bottom:24px}.status{display:inline-flex;border-radius:20px;padding:5px 12px;background:#f5ebcf;color:#74510e;font-size:13px;margin-bottom:20px}.steps{display:grid;grid-template-columns:repeat(3,1fr);gap:24px}.number{width:34px;height:34px;background:#e3f0e5;border-radius:50%;display:grid;place-items:center;font-weight:700;color:var(--green)}p{margin:10px 0 16px}.muted{color:var(--muted)}button,.button{display:inline-block;border:0;border-radius:8px;background:var(--green);color:white;padding:11px 17px;font:600 14px system-ui;cursor:pointer;text-decoration:none}button:focus-visible,a:focus-visible,summary:focus-visible{outline:3px solid #a2b555;outline-offset:3px}.links{display:flex;flex-wrap:wrap;gap:16px;margin-top:18px}.links a{font-size:14px}input{width:100%;font:16px system-ui;padding:14px 16px;border:1px solid #a8bcb0;border-radius:8px;margin-bottom:16px}.entity{border-top:1px solid var(--line)}summary{cursor:pointer;display:flex;justify-content:space-between;gap:15px;padding:16px 2px}summary span{font-size:13px;color:var(--muted)}code{font-family:ui-monospace,Consolas,monospace;font-size:14px}.scroll{overflow-x:auto}table{width:100%;border-collapse:collapse;font-size:13px;margin-bottom:20px}th,td{text-align:left;padding:9px 12px;border-bottom:1px solid var(--line)}th{background:#edf3ed}td:last-child{max-width:380px;overflow-wrap:anywhere}footer{font-size:13px;color:var(--muted)}textarea{width:100%;height:200px;font:12px/1.5 Consolas,monospace;margin-top:16px}.two{display:grid;grid-template-columns:1fr 1fr;gap:24px}.note{border-left:3px solid #8eae90;padding-left:15px}li{margin-bottom:9px}[hidden]{display:none!important}@media(max-width:760px){.steps,.two{grid-template-columns:1fr}.panel{padding:22px}.stat{flex:1}.stat span{white-space:nowrap}}
</style></head><body><header><div class="eyebrow">Smart Vehicle Maintenance &amp; Service Management Platform</div><h1>Your FYP database,<br>ready to set up.</h1><p>PostgreSQL tables, customer and workshop access rules, servicing workflows and a maintenance plan. Based on your ERD and vehicle project documents.</p><div class="stats"><div class="stat"><strong>19</strong><span>application tables</span></div><div class="stat"><strong>4</strong><span>application roles</span></div><div class="stat"><strong>${pass}/${validation.checks.length}</strong><span>local SQL checks passed</span></div></div></header>
<main><section class="panel"><div class="status">Built locally · Cloud hosting pending</div><h2>Make it editable and shareable</h2><div class="steps"><div><div class="number">1</div><h3>Create your project</h3><p>Sign in to <a href="https://supabase.com/dashboard" target="_blank" rel="noreferrer">Supabase</a> and create a new project in your team's organization.</p></div><div><div class="number">2</div><h3>Run the database installer</h3><p>In the new project's SQL Editor, paste the complete installer and run it once.</p><button id="copy">Copy installer SQL</button><p id="copy-result" role="status" aria-live="polite"></p></div><div><div class="number">3</div><h3>Edit rows and invite teammates</h3><p>Use Table Editor to edit data. Invite individual team accounts through organization settings, then set up your app administrator.</p></div></div><textarea id="sql" aria-label="Database installer SQL" hidden></textarea><div class="links"><a href="INSTALL.sql">Open SQL installer</a><a href="README.md">Full setup guide</a><a href="sql/bootstrap-admin.sql">Assign first app admin</a><a href="docs/OPERATIONS.md">Sharing and backups</a></div></section>
<div class="two"><section class="panel"><h2>What it supports</h2><ul><li>Customer accounts, vehicles and mileage history</li><li>Bookings, service records and replaced parts</li><li>Maintenance rules, condition estimates and reminders</li><li>Promotions, follow-ups and loyalty points</li><li>Approved knowledge and private AI conversations</li></ul><a href="docs/DESIGN.md">Read the requirements and design decisions</a></section><section class="panel"><h2>Keep it maintainable</h2><p>Keep migrations in a private Git repository. Invite teammates with their own accounts. Take protected off-site backups and test a restore.</p><p class="note">Reminder scheduling, external messages and the AI model need application integrations. The included database does not configure those services.</p><div class="links"><a href="docs/API_EXAMPLES.md">App integration examples</a><a href="docs/VALIDATION.md">Test evidence</a><a href="docs/ERD.mmd">Editable ERD</a></div></section></div>
<section class="panel"><h2>Explore the schema</h2><p class="muted">Search a table or column, then expand its definition. This reference is local; edit live data in your Supabase Table Editor.</p><label for="search" class="eyebrow">Find a table or column</label><input id="search" type="search" placeholder="Try vehicles, appointments or mileage"><div id="empty" hidden>No matching tables.</div>${cards}</section>
<footer>Generated from the tested PostgreSQL schema. The table reference also includes database views. Auth is managed by Supabase; private audit history is excluded from this public table reference. Test run: ${esc(validation.run_at)}.</footer></main>
<script>const installer=${JSON.stringify(installer).replaceAll('<', '\\u003c')};document.getElementById('copy').addEventListener('click',async()=>{const result=document.getElementById('copy-result');try{await navigator.clipboard.writeText(installer);result.textContent='Copied. Paste into SQL Editor in your new project.'}catch{const box=document.getElementById('sql');box.hidden=false;box.value=installer;box.focus();box.select();result.textContent='Press Ctrl+C to copy the selected SQL.'}});document.getElementById('search').addEventListener('input',event=>{const term=event.target.value.trim().toLowerCase();let shown=0;document.querySelectorAll('.entity').forEach(card=>{card.hidden=!card.dataset.search.includes(term);if(!card.hidden)shown++});document.getElementById('empty').hidden=shown>0});</script></body></html>`;

// If deployment.json says the project is live, replace the setup steps with a live project panel.
let output = html;
try {
  const live = JSON.parse(await readFile(path.join(root, 'deployment.json'), 'utf8'));
  if (live.status === 'live') {
    const panel = `<section class="panel"><div class="status" style="background:#e1f0e4;color:#175b37">Live · Singapore · ${esc(live.project_name)}</div><h2>Edit your database and share access</h2><div class="steps"><div><div class="number">1</div><h3>Open your live tables</h3><p>Your 19-table database is installed. Open the Table Editor to add or edit records.</p><a class="button" href="${esc(live.table_editor_url)}" target="_blank" rel="noreferrer">Open live database</a></div><div><div class="number">2</div><h3>Connect your app</h3><p>Your local <code>.env</code> has the project URL and publishable key. Generated TypeScript types and app examples are included.</p><a href="docs/API_EXAMPLES.md">View app integration examples</a></div><div><div class="number">3</div><h3>Invite your teammates</h3><p>Invite individual accounts through your organization's member settings. App user roles are configured separately.</p><a href="${esc(live.organization_members_url)}" target="_blank" rel="noreferrer">Manage team access</a></div></div><div class="links"><a href="docs/DEPLOYMENT.md">Live project details</a><a href="sql/bootstrap-admin.sql">Assign first app admin</a><a href="docs/OPERATIONS.md">Sharing and backups</a></div><details style="margin-top:18px"><summary>Installer for another empty project</summary><p>Do not run this installer again on your live database. Use it only to create a new copy.</p><button id="copy">Copy installer for a new project</button><p id="copy-result" role="status" aria-live="polite"></p><textarea id="sql" aria-label="Database installer SQL" hidden></textarea><a href="INSTALL.sql">Open installer SQL</a></details></section>`;
    output = output
      .replace(/<section class="panel"><div class="status">[\s\S]*?<\/section>/, panel)
      .replace('ready to set up.', 'live and ready.');
  }
} catch (e) {
  // A missing deployment.json means the project is not deployed yet.
  if (e.code !== 'ENOENT') throw e;
}

await writeFile(path.join(root, 'START-HERE.html'), output);
console.log('Built START-HERE.html with ' + tables.length + ' table/view references.');
