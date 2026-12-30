import { createApi } from './api.js';

const $ = (sel, root = document) => root.querySelector(sel);
const main = $('#main');
const dialog = $('#dialog');
let api;
let user;
let data;

// ---------- Helpers ----------
// html`` escapes every value, so customer-entered text cannot inject markup.
class Safe { constructor(s) { this.s = s; } toString() { return this.s; } }
const esc = (v) => {
  if (v instanceof Safe) return v.s;
  if (Array.isArray(v)) return v.map(esc).join('');
  return String(v ?? '').replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);
};
const html = (strings, ...values) => new Safe(strings.reduce((out, s, i) => out + esc(values[i - 1]) + s));

const TZ = 'Asia/Singapore';
const dateTime = (iso) => new Date(iso).toLocaleString('en-SG', { timeZone: TZ, dateStyle: 'medium', timeStyle: 'short' });
const date = (d) => (d ? new Date(`${d}T00:00:00Z`).toLocaleDateString('en-SG', { timeZone: 'UTC', dateStyle: 'medium' }) : '–');
const sgDay = (iso) => new Date(iso).toLocaleDateString('en-CA', { timeZone: TZ });
const km = (n) => `${Number(n).toLocaleString('en-SG')} km`;
const money = (n, currency = 'SGD') => `${currency} ${Number(n).toFixed(2)}`;
// The database compares service dates with its own UTC date, so use UTC here too.
const today = () => new Date().toISOString().slice(0, 10);

const LABELS = {
  pending: 'Pending', approved: 'Approved', rescheduled: 'Rescheduled', in_progress: 'In progress',
  completed: 'Completed', rejected: 'Rejected', cancelled: 'Cancelled',
  good: 'Good', monitor: 'Monitor', replace_soon: 'Replace soon', unknown: 'Unknown',
  open: 'Open', contacted: 'Contacted', resolved: 'Resolved', dismissed: 'Dismissed',
  service_due: 'Service due', inactive_customer: 'Inactive customer', promotion: 'Promotion', other: 'Other',
};
const badge = (s) => html`<span class="badge ${s}">${LABELS[s] ?? s}</span>`;
const options = (list, selected) => list.map(([value, label]) =>
  html`<option value="${value}" ${value === selected ? 'selected' : ''}>${label}</option>`);
const labelled = (keys) => keys.map((k) => [k, LABELS[k]]);

const byId = (list, id) => list.find((x) => x.id === id);
const vehicleOf = (id) => byId(data.vehicles, id);
const ownerOf = (v) => byId(data.profiles, v?.customer_id);
const typeName = (id) => byId(data.serviceTypes, id)?.name ?? 'Service';
const vehicleLink = (id) => {
  const v = vehicleOf(id);
  return v ? html`<a href="#/vehicles/${v.id}">${v.vehicle_number}</a>` : 'Archived vehicle';
};
const table = (heads, rows, empty) => (rows.length
  ? html`<div class="scroll"><table><thead><tr>${heads.map((h) => html`<th>${h}</th>`)}</tr></thead><tbody>${rows}</tbody></table></div>`
  : html`<p class="muted">${empty}</p>`);

let toastTimer;
function toast(message, isError = false) {
  const el = $('#toast');
  el.textContent = message;
  el.className = isError ? 'show error' : 'show';
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => { el.className = ''; }, 5000);
}

// Runs a change once (button disabled while saving), then reloads the data.
async function save(button, action, message) {
  button.disabled = true;
  try {
    await action();
  } catch (e) {
    toast(e.message, true);
    button.disabled = false;
    return false;
  }
  toast(message);
  try {
    data = await api.load();
    route();
  } catch (e) {
    toast(`Saved, but the page could not refresh: ${e.message}`, true);
  }
  return true;
}

function openForm(title, body, submitLabel, onSubmit) {
  dialog.innerHTML = html`<form><h2>${title}</h2>${body}
    <div class="actions"><button>${submitLabel}</button><button type="button" class="secondary" data-close>Back</button></div></form>`;
  $('[data-close]', dialog).onclick = () => dialog.close();
  $('form', dialog).onsubmit = async (e) => {
    e.preventDefault();
    if (await onSubmit(Object.fromEntries(new FormData(e.target)), e.submitter ?? $('button', e.target))) dialog.close();
  };
  dialog.showModal();
}

// ---------- Pages ----------
function dashboard() {
  const m = data.metrics;
  const todays = data.appointments
    .filter((a) => sgDay(a.scheduled_date) === sgDay(new Date()) && !['cancelled', 'rejected'].includes(a.status))
    .sort((a, b) => a.scheduled_date.localeCompare(b.scheduled_date));
  const tiles = [
    ['Pending bookings', m.pending_bookings, '#/bookings'],
    ['Bookings this month', m.bookings_this_month, '#/bookings'],
    ['Vehicles due for service', m.vehicles_with_due_reminders, '#/followups'],
    ['Open follow-ups', m.open_followups, '#/followups'],
  ];
  main.innerHTML = html`<h2>Welcome, ${user.full_name || 'workshop user'}</h2>
    <div class="tiles">${tiles.map(([label, n, href]) => html`<a class="card tile" href="${href}"><strong>${n}</strong>${label}</a>`)}</div>
    <section class="card"><h3>Today's bookings</h3>
      ${table(['Time', 'Vehicle', 'Service', 'Status'], todays.map((a) => html`<tr><td>${dateTime(a.scheduled_date)}</td>
        <td>${vehicleLink(a.vehicle_id)}</td><td>${typeName(a.service_type_id)}</td><td>${badge(a.status)}</td></tr>`), 'No bookings today.')}</section>
    <section class="card"><h3>Most common services</h3>
      ${table(['Service', 'Jobs'], m.common_service_categories.map((c) => html`<tr><td>${c.name}</td><td>${c.services}</td></tr>`), 'No services recorded yet.')}</section>`;
}

const ACTIVE = ['pending', 'approved', 'rescheduled', 'in_progress'];
let bookingFilter = 'active';

// Only offers the status changes the database allows.
function bookingActions(a) {
  const button = (action, label, cls = '') => html`<button class="small ${cls}" data-action="${action}" data-id="${a.id}">${label}</button>`;
  const complete = html`<a class="button small" href="#/service?appointment=${a.id}">Complete</a>`;
  if (a.status === 'pending') return [button('approved', 'Approve'), button('rescheduled', 'Reschedule', 'secondary'), button('rejected', 'Reject', 'danger')];
  if (['approved', 'rescheduled'].includes(a.status)) return [button('in_progress', 'Start'), complete, button('rescheduled', 'Reschedule', 'secondary'), button('cancelled', 'Cancel', 'danger')];
  if (a.status === 'in_progress') return [complete, button('cancelled', 'Cancel', 'danger')];
  return [];
}

function bookings() {
  const rows = data.appointments
    .filter((a) => bookingFilter === 'all' || (bookingFilter === 'active' ? ACTIVE.includes(a.status) : a.status === bookingFilter))
    .sort((a, b) => (bookingFilter === 'active' ? 1 : -1) * a.scheduled_date.localeCompare(b.scheduled_date));
  main.innerHTML = html`<h2>Bookings</h2>
    <label class="inline">Show <select id="filter">${options([['active', 'Active'], ['all', 'All'],
      ...labelled([...ACTIVE, 'completed', 'rejected', 'cancelled'])], bookingFilter)}</select></label>
    <section class="card">${table(['Date and time', 'Vehicle', 'Customer', 'Service', 'Status', 'Actions'], rows.map((a) => {
      const owner = ownerOf(vehicleOf(a.vehicle_id));
      return html`<tr><td>${dateTime(a.scheduled_date)}</td><td>${vehicleLink(a.vehicle_id)}</td>
        <td>${owner?.full_name}<br><small>${owner?.phone}</small></td>
        <td>${typeName(a.service_type_id)}<br><small>${a.notes}</small></td>
        <td>${badge(a.status)}<br><small>${a.status_reason}</small></td>
        <td><div class="actions">${bookingActions(a)}</div></td></tr>`;
    }), 'No bookings to show.')}</section>`;

  $('#filter').onchange = (e) => { bookingFilter = e.target.value; bookings(); };
  main.querySelectorAll('[data-action]').forEach((b) => {
    b.onclick = () => {
      const { action, id } = b.dataset;
      const done = `Booking is now ${LABELS[action].toLowerCase()}.`;
      if (['approved', 'in_progress'].includes(action)) { save(b, () => api.manageAppointment(id, action), done); return; }
      const reason = html`<label>Reason (the customer may see this)<textarea name="reason" maxlength="2000" required></textarea></label>`;
      const [title, body] = {
        rescheduled: ['Reschedule booking', html`<label>New date and time (Singapore)<input type="datetime-local" name="when" required></label>${reason}`],
        rejected: ['Reject booking', reason],
        cancelled: ['Cancel booking', reason],
      }[action];
      openForm(title, body, title, (f, btn) => save(btn, () => api.manageAppointment(id, action, {
        reason: f.reason, date: f.when ? new Date(`${f.when}:00+08:00`).toISOString() : undefined,
      }), done));
    };
  });
}

function vehicles() {
  main.innerHTML = html`<h2>Vehicles</h2>
    <label class="inline">Search <input id="search" type="search" placeholder="Plate, model or customer"></label>
    <section class="card" id="list"></section>`;
  const draw = () => {
    const q = $('#search').value.trim().toLowerCase();
    const rows = data.vehicles.filter((v) =>
      `${v.vehicle_number} ${v.brand} ${v.model} ${ownerOf(v)?.full_name}`.toLowerCase().includes(q));
    $('#list').innerHTML = table(['Vehicle', 'Model', 'Customer', 'Mileage', 'Last service'], rows.map((v) => html`<tr>
      <td>${vehicleLink(v.id)}</td><td>${v.brand} ${v.model} (${v.manufacture_year})</td><td>${ownerOf(v)?.full_name}</td>
      <td>${km(v.current_mileage)}</td><td>${date(data.records.find((r) => r.vehicle_id === v.id)?.service_date)}</td></tr>`), 'No vehicles found.');
  };
  $('#search').oninput = draw;
  draw();
}

function vehicleDetail(id) {
  const v = vehicleOf(id);
  if (!v) { main.innerHTML = html`<h2>Vehicle not found</h2><a href="#/vehicles">Back to vehicles</a>`; return; }
  const owner = ownerOf(v);
  const records = data.records.filter((r) => r.vehicle_id === id);
  main.innerHTML = html`<a href="#/vehicles">← All vehicles</a>
    <h2>${v.vehicle_number}</h2>
    <section class="card"><p>${v.brand} ${v.model} (${v.manufacture_year}) · ${km(v.current_mileage)}</p>
      <p>Customer: ${owner?.full_name} ${owner?.phone ? `· ${owner.phone}` : ''}</p>
      <a class="button" href="#/service?vehicle=${v.id}">Record service</a></section>
    <section class="card"><h3>Parts condition</h3>
      ${table(['Part', 'Estimate', 'Last replaced', 'Notes', ''], data.parts.map((p) => {
        const c = data.conditions.find((x) => x.vehicle_id === id && x.part_id === p.id);
        return html`<tr><td>${p.part_name}</td><td>${badge(c?.estimated_condition ?? 'unknown')}</td><td>${date(c?.last_replaced_date)}</td>
          <td>${c?.condition_notes}</td><td><button class="small secondary" data-part="${p.id}">Update</button></td></tr>`;
      }), 'No parts set up.')}
      <p class="muted">Estimates use recorded data and service intervals. They don't replace a professional inspection.</p></section>
    <section class="card"><h3>Service history</h3>
      ${table(['Date', 'Service', 'Mileage', 'Parts replaced', 'Remarks', 'Total'], records.map((r) => html`<tr>
        <td>${date(r.service_date)}</td><td>${typeName(r.service_type_id)}<br><small>${byId(data.profiles, r.serviced_by)?.full_name}</small></td>
        <td>${km(r.mileage)}</td>
        <td>${data.recordParts.filter((p) => p.service_record_id === r.id)
          .map((p) => `${byId(data.parts, p.part_id)?.part_name ?? 'Retired part'} × ${Number(p.quantity)}`).join(', ') || '–'}</td>
        <td>${r.remarks}</td><td>${money(r.total_cost, r.currency)}</td></tr>`), 'No services recorded yet.')}</section>`;

  main.querySelectorAll('[data-part]').forEach((b) => {
    b.onclick = () => {
      const part = byId(data.parts, b.dataset.part);
      const c = data.conditions.find((x) => x.vehicle_id === id && x.part_id === part.id);
      openForm(`${part.part_name} inspection`, html`<label>Condition<select name="status">
          ${options(labelled(['good', 'monitor', 'replace_soon', 'unknown']), c?.inspected_condition ?? 'good')}</select></label>
        <label>Notes (the customer may see this)<textarea name="notes">${c?.condition_notes}</textarea></label>`, 'Save condition',
      (f, btn) => save(btn, () => api.savePartCondition(id, part.id, f.status, f.notes), 'Condition saved.'));
    };
  });
}

function service(params) {
  const appointment = byId(data.appointments, params.get('appointment'));
  if (appointment && !['approved', 'rescheduled', 'in_progress'].includes(appointment.status)) {
    main.innerHTML = html`<h2>Record service</h2><p>This booking is ${LABELS[appointment.status].toLowerCase()}, so it can't be completed.</p><a href="#/bookings">Back to bookings</a>`;
    return;
  }
  const vehicleId = appointment?.vehicle_id ?? params.get('vehicle') ?? '';
  const types = data.serviceTypes.filter((t) => t.is_active || t.id === appointment?.service_type_id);
  main.innerHTML = html`<h2>Record service</h2>
    <p class="muted">${appointment ? `For the booking on ${dateTime(appointment.scheduled_date)}. Saving marks it as completed.` : 'Walk-in service. To complete a booking, use the Complete button on the Bookings page.'}</p>
    <form class="card" id="service"><div class="grid">
      <label>Vehicle<select name="vehicle" required ${appointment ? 'disabled' : ''}><option value="">Choose a vehicle</option>
        ${options(data.vehicles.map((v) => [v.id, `${v.vehicle_number} – ${v.brand} ${v.model}`]), vehicleId)}</select></label>
      <label>Service type<select name="type" required ${appointment ? 'disabled' : ''}><option value="">Choose a service</option>
        ${options(types.map((t) => [t.id, t.name]), appointment?.service_type_id)}</select></label>
      <label>Service date<input type="date" name="date" value="${today()}" max="${today()}" required></label>
      <label>Mileage (km)<input type="number" name="mileage" min="0" step="1" required></label></div>
      <fieldset><legend>Parts replaced</legend><div id="lines"></div>
        <button type="button" class="secondary small" id="add">Add part</button></fieldset>
      <div class="grid"><label>Labour and other charges (SGD)<input type="number" name="labour" min="0" step="0.01" value="0" required></label>
        <p class="total">Total: <strong id="total"></strong></p></div>
      <label>Remarks (the customer can see this)<textarea name="remarks"></textarea></label>
      <button>Save service</button></form>`;

  const form = $('#service');
  const lines = $('#lines');
  const cents = (el) => Math.round(Number(el.value || 0) * 100); // whole cents avoid rounding errors
  const total = () => ([...lines.querySelectorAll('[name=cost]')].reduce((sum, el) => sum + cents(el), 0) + cents(form.elements.labour)) / 100;
  const update = () => { $('#total').textContent = money(total()); };
  const setMinimum = () => {
    const current = vehicleOf(form.elements.vehicle.value)?.current_mileage;
    form.elements.mileage.min = current ?? 0;
    form.elements.mileage.placeholder = current === undefined ? '' : `At least ${current}`;
  };
  $('#add').onclick = () => {
    const row = document.createElement('div');
    row.className = 'line';
    row.innerHTML = html`<label>Part<select name="part" required><option value="">Choose a part</option>${options(data.parts.map((p) => [p.id, p.part_name]))}</select></label>
      <label>Quantity<input type="number" name="quantity" min="0.01" step="0.01" value="1" required></label>
      <label>Line total (SGD)<input type="number" name="cost" min="0" step="0.01" required></label>
      <button type="button" class="danger small">Remove</button>`;
    $('button', row).onclick = () => { row.remove(); update(); };
    lines.append(row);
  };
  form.elements.vehicle.onchange = setMinimum;
  form.oninput = update;
  setMinimum();
  update();

  form.onsubmit = async (e) => {
    e.preventDefault();
    const parts = [...lines.children].map((row) => ({
      part_id: $('[name=part]', row).value, quantity: Number($('[name=quantity]', row).value), cost: Number($('[name=cost]', row).value),
    }));
    if (new Set(parts.map((p) => p.part_id)).size < parts.length) { toast('Each part can only be listed once. Combine the quantities.', true); return; }
    const f = form.elements;
    const target = f.vehicle.value;
    const saved = await save($('button:not([type=button])', form), () => api.completeService({
      vehicleId: target, appointmentId: appointment?.id ?? null, serviceTypeId: f.type.value, date: f.date.value,
      mileage: Number(f.mileage.value), total: total(), remarks: f.remarks.value, parts,
    }), 'Service recorded.');
    if (saved) location.hash = `#/vehicles/${target}`;
  };
}

function followups() {
  const isOpen = (f) => ['open', 'contacted'].includes(f.status);
  const rows = [...data.followups].sort((a, b) => isOpen(b) - isOpen(a) || a.followup_date.localeCompare(b.followup_date));
  main.innerHTML = html`<h2>Follow-ups</h2>
    <section class="card"><h3>Overdue vehicles</h3>
      ${table(['Vehicle', 'Customer', 'Phone', 'Overdue reminders', ''], data.atRisk.map((r) => {
        const owner = ownerOf(vehicleOf(r.vehicle_id));
        return html`<tr><td>${vehicleLink(r.vehicle_id)}</td><td>${owner?.full_name}</td><td>${owner?.phone}</td><td>${r.overdue_reminders}</td>
          <td><button class="small" data-add="${r.vehicle_id}">Add follow-up</button></td></tr>`;
      }), 'No overdue vehicles.')}
      <button class="secondary" id="generate">Check for due maintenance</button>
      <p class="muted">This also sends in-app reminders to customers whose maintenance is due.</p></section>
    <section class="card"><h3>Follow-up list</h3>
      ${table(['Date', 'Vehicle', 'Customer', 'Type', 'Notes', 'Status'], rows.map((f) => html`<tr><td>${date(f.followup_date)}</td>
        <td>${vehicleLink(f.vehicle_id)}</td><td>${ownerOf(vehicleOf(f.vehicle_id))?.full_name}</td><td>${LABELS[f.followup_type]}</td><td>${f.notes}</td>
        <td><select data-followup="${f.id}" aria-label="Status">${options(labelled(['open', 'contacted', 'resolved', 'dismissed']), f.status)}</select></td></tr>`), 'No follow-ups yet.')}
      <button id="new">New follow-up</button></section>`;

  const add = (vehicleId) => openForm('New follow-up', html`
    <label>Vehicle<select name="vehicle_id" required><option value="">Choose a vehicle</option>${options(data.vehicles.map((v) => [v.id, v.vehicle_number]), vehicleId)}</select></label>
    <label>Type<select name="followup_type">${options(labelled(['service_due', 'inactive_customer', 'promotion', 'other']))}</select></label>
    <label>Follow up on<input type="date" name="followup_date" value="${sgDay(new Date())}" required></label>
    <label>Notes (workshop only)<textarea name="notes"></textarea></label>`, 'Save follow-up',
  (f, btn) => save(btn, () => api.addFollowup(f), 'Follow-up saved.'));

  $('#new').onclick = () => add();
  main.querySelectorAll('[data-add]').forEach((b) => { b.onclick = () => add(b.dataset.add); });
  main.querySelectorAll('[data-followup]').forEach((el) => {
    el.onchange = async () => {
      if (!await save(el, () => api.setFollowupStatus(el.dataset.followup, el.value), 'Follow-up updated.')) route();
    };
  });
  $('#generate').onclick = (e) => save(e.target, api.generateReminders, 'Maintenance check finished.');
}

function signIn(message = '') {
  $('#nav').hidden = true;
  main.innerHTML = html`<form class="card signin"><h2>Workshop sign in</h2><p class="error-text" role="alert">${message}</p>
    <label>Email<input type="email" name="email" autocomplete="username" required></label>
    <label>Password<input type="password" name="password" autocomplete="current-password" required></label>
    <button>Sign in</button></form>`;
  $('form', main).onsubmit = async (e) => {
    e.preventDefault();
    const f = new FormData(e.target);
    $('button', e.target).disabled = true;
    try {
      user = await api.signIn(f.get('email'), f.get('password'));
      await start();
    } catch (err) { signIn(err.message); }
  };
}

// ---------- Start-up and navigation ----------
function route() {
  if (!data) return;
  const [path, query] = location.hash.replace(/^#\/?/, '').split('?');
  const [page, id] = path.split('/');
  const pages = { dashboard, bookings, vehicles: () => (id ? vehicleDetail(id) : vehicles()), service: () => service(new URLSearchParams(query)), followups };
  const current = Object.hasOwn(pages, page) ? page : 'dashboard';
  document.querySelectorAll('#nav a').forEach((a) => {
    if (a.hash === `#/${current}`) a.setAttribute('aria-current', 'page');
    else a.removeAttribute('aria-current');
  });
  pages[current]();
}

async function start() {
  data = await api.load();
  $('#nav').hidden = false;
  route();
}

window.addEventListener('hashchange', () => {
  if (!data) return;
  if (dialog.open) dialog.close();
  route();
});
$('#signout').onclick = async () => { await api.signOut(); data = null; user = null; signIn(); };

try {
  api = await createApi();
  $('#demo').hidden = !api.demo;
  $('#signout').hidden = api.demo;
  user = await api.currentUser();
  if (user) await start(); else signIn();
} catch (e) {
  if (api) signIn(e.message);
  else main.innerHTML = html`<p class="error-text">Could not start: ${e.message}</p>`;
}
