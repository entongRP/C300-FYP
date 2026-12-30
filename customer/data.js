// Sample data for the customer pages. Changes last until the page is refreshed.
export const customer = {
  name: 'Demo Customer',
  email: 'customer@example.com',
  vehicles: [{ id: 1, name: 'Toyota Corolla', plate: 'SGX 1234 A', mileage: 42000, primary: true }],
  services: [{ vehicleId: 1, date: '2026-06-12', type: 'Engine oil service' }],
  bookings: [],
  reminders: [{ id: 1, vehicleId: 1, title: 'Next service', date: '2027-01-15', complete: false }],
};
