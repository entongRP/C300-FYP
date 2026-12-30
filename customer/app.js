import { customer } from './data.js';

const main = document.querySelector('#main');
const vehicle = (id) => customer.vehicles.find((v) => v.id === Number(id));
const nextId = (items) => Math.max(0, ...items.map((item) => item.id)) + 1;

function element(tag, text, className) {
  const node = document.createElement(tag);
  if (text !== undefined) node.textContent = text;
  if (className) node.className = className;
  return node;
}

function card(title, lines = []) {
  const node = element('section', undefined, 'card');
  node.append(element('h3', title));
  lines.forEach((line) => node.append(element('p', line)));
  main.append(node);
  return node;
}

function link(parent, label, path) {
  const node = element('a', label, 'button');
  node.href = `#/${path}`;
  parent.append(node);
}

function action(parent, label, callback) {
  const node = element('button', label);
  node.type = 'button';
  node.onclick = callback;
  parent.append(node);
}

function form(title, fields, submit) {
  const section = card(title);
  const node = element('form');
  fields.forEach(({ name, label, type = 'text', value = '', options, min }) => {
    const wrapper = element('label', label);
    const input = element(options ? 'select' : 'input');
    input.name = name;
    if (options) options.forEach(([id, text]) => {
      const option = element('option', text);
      option.value = id;
      input.append(option);
    });
    else input.type = type;
    input.value = value;
    input.required = true;
    if (min !== undefined) input.min = min;
    wrapper.append(input);
    node.append(wrapper);
  });
  const button = element('button', 'Save');
  node.append(button);
  node.onsubmit = (event) => {
    event.preventDefault();
    submit(Object.fromEntries(new FormData(node)));
  };
  section.append(node);
}

function home() {
  main.append(element('h2', `Welcome, ${customer.name}`));
  const primary = customer.vehicles.find((v) => v.primary);
  const section = card('Primary vehicle', primary ? [primary.name, primary.plate, `${primary.mileage} km`] : ['No primary vehicle yet.']);
  section.classList.add('hero');
  link(section, 'Manage vehicles', 'vehicles');
  const shortcuts = card('Quick links');
  link(shortcuts, 'Service booklet', 'booklet');
  link(shortcuts, 'Book service', 'booking');
}

function vehicles() {
  main.append(element('h2', 'Vehicle management'));
  customer.vehicles.forEach((v) => {
    const section = card(v.name, [v.plate, `${v.mileage} km`, v.primary ? 'Primary vehicle' : '']);
    link(section, 'View vehicle', `vehicle/${v.id}`);
    if (!v.primary) action(section, 'Set as primary', () => {
      customer.vehicles.forEach((item) => { item.primary = item.id === v.id; });
      render();
    });
    action(section, 'Edit', () => { location.hash = `#/edit/${v.id}`; });
    action(section, 'Delete', () => {
      if (!confirm('Delete this vehicle from the demo?')) return;
      customer.vehicles = customer.vehicles.filter((item) => item.id !== v.id);
      if (v.primary && customer.vehicles.length) customer.vehicles[0].primary = true;
      render();
    });
  });
  vehicleForm();
}

function vehicleForm(existing) {
  form(existing ? 'Edit vehicle' : 'Add vehicle', [
    { name: 'name', label: 'Make and model', value: existing?.name },
    { name: 'plate', label: 'Vehicle number', value: existing?.plate },
    { name: 'mileage', label: 'Mileage (km)', type: 'number', min: 0, value: existing?.mileage ?? 0 },
  ], (values) => {
    const details = { ...values, mileage: Number(values.mileage) };
    if (existing) Object.assign(existing, details);
    else customer.vehicles.push({ ...details, id: nextId(customer.vehicles), primary: !customer.vehicles.length });
    location.hash = '#/vehicles';
    render();
  });
}

function vehiclePage(id) {
  const v = vehicle(id);
  if (!v) return missing();
  main.append(element('h2', 'Vehicle overview'));
  const section = card(v.name, [v.plate, `Mileage: ${v.mileage} km`]);
  link(section, 'Edit vehicle', `edit/${v.id}`);
  link(section, 'Book service', 'booking');
  const reminders = customer.reminders.filter((r) => r.vehicleId === v.id && !r.complete);
  card('Upcoming reminders', reminders.map((r) => `${r.title} · ${r.date}`).concat(reminders.length ? [] : ['No upcoming reminders.']));
}

function booklet() {
  main.append(element('h2', 'Digital service booklet'));
  if (!customer.services.length) card('Service history', ['No service records yet.']);
  customer.services.forEach((s) => card(s.type, [vehicle(s.vehicleId)?.name ?? 'Archived vehicle', s.date]));
  customer.bookings.forEach((b) => card(`Booking · ${b.type}`, [b.date, b.status]));
}

function booking() {
  main.append(element('h2', 'Appointment booking'));
  if (!customer.vehicles.length) {
    link(card('Add a vehicle first'), 'Manage vehicles', 'vehicles');
    return;
  }
  form('Request a service', [
    { name: 'vehicleId', label: 'Vehicle', options: customer.vehicles.map((v) => [v.id, v.name]) },
    { name: 'type', label: 'Service type', options: [['General service', 'General service'], ['Engine oil service', 'Engine oil service'], ['Tyre service', 'Tyre service']] },
    { name: 'date', label: 'Preferred date and time', type: 'datetime-local' },
  ], (values) => {
    customer.bookings.push({ ...values, vehicleId: Number(values.vehicleId), status: 'Pending' });
    location.hash = '#/booklet';
    render();
  });
}

function reminders() {
  main.append(element('h2', 'Maintenance reminders'));
  customer.reminders.forEach((r) => {
    const section = card(r.title, [r.date, r.complete ? 'Complete' : 'Upcoming']);
    if (!r.complete) action(section, 'Mark complete', () => { r.complete = true; render(); });
  });
  if (customer.vehicles.length) form('Add reminder', [
    { name: 'vehicleId', label: 'Vehicle', options: customer.vehicles.map((v) => [v.id, v.name]) },
    { name: 'title', label: 'Reminder name' },
    { name: 'date', label: 'Date', type: 'date' },
  ], (values) => {
    customer.reminders.push({ ...values, id: nextId(customer.reminders), vehicleId: Number(values.vehicleId), complete: false });
    render();
  });
}

function profile() {
  main.append(element('h2', 'Customer profile'));
  form('Personal details', [
    { name: 'name', label: 'Name', value: customer.name },
    { name: 'email', label: 'Email', type: 'email', value: customer.email },
  ], (values) => { Object.assign(customer, values); render(); });
}

function missing() {
  card('Page not found', ['Use the navigation above to return to a page.']);
}

function render() {
  const path = location.hash.replace(/^#\/?/, '') || 'home';
  const [page, id] = path.split('/');
  const activePage = ['vehicle', 'edit'].includes(page) ? 'vehicles' : page;
  main.replaceChildren();
  document.querySelector('.screen-content').scrollTop = 0;
  document.querySelectorAll('nav a').forEach((a) => {
    if (a.hash === `#/${activePage}`) a.setAttribute('aria-current', 'page');
    else a.removeAttribute('aria-current');
  });
  const pages = { home, vehicles, booklet, booking, reminders, profile, vehicle: () => vehiclePage(id), edit: () => {
    const v = vehicle(id);
    if (v) vehicleForm(v);
    else missing();
  } };
  (pages[page] ?? missing)();
}

window.addEventListener('hashchange', () => {
  render();
});
render();
