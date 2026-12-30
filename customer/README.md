# Customer mobile website

This starter contains mobile-first customer pages using plain HTML, CSS and JavaScript. It uses a fixed bottom navigation bar, touch-sized controls and a single column layout that also works on larger screens. It runs in a mobile browser.

On a desktop browser, the pages appear inside a phone frame. On a phone, the app fills the screen. The frame is a preview of the same interactive pages.

- `index.html` contains the page layout and navigation.
- `styles.css` contains the visual styles.
- `app.js` contains the pages, forms and navigation.
- `data.js` contains sample customer data.

The starter includes vehicle management and overview, a service booklet, appointment requests, reminders and a profile page.

To run it locally, open a terminal in the repository root and run `python -m http.server 8000`. Then open `http://localhost:8000/customer/` in your browser.

Changes use sample data in memory and reset when the page is refreshed. Appointment requests are not sent to the workshop. The team can connect the pages to the shared database as a later integration step.
