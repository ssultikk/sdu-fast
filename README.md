# SDU Fast — food ordering and pickup on campus

**Live demo:** https://ssultikk.github.io/sdu-fast/

INF 106 Research Project · Track: Software Development · Topic S6 (a web application with a database and SQL)

Team: Sultan Makulbek, Ulan Kaiyrzhanuly, Roman Chuyev, Symbat Mombek

![ER diagram](docs/er-diagram.png)

## The problem

Every day at lunch there are long queues in the canteen and coffee places at SDU. Students lose a big part of their break in the queue. Teachers are often busy between classes and have no time to go and buy food.

## Our survey (72 SDU students)

We asked SDU students with a Google Forms survey (10 questions, 72 answers). Full results: [`data/survey-results.csv`](data/survey-results.csv), screenshots: [`docs/survey-screenshots.pdf`](docs/survey-screenshots.pdf).

| Question | Answer |
|---|---|
| How often do you wait in a queue at the canteen? | 44% often or always |
| How often do you have only 5–10 minutes to get food? | 40% often or always |
| 10 minutes between classes and you want a coffee? | 53% skip it or wait until later |
| Studying in the library and want a coffee? | 26% would order it if delivery was available |
| How useful is food delivery to your classroom? | 42% quite or very useful |
| If delivery inside SDU existed, how often would you use it? | 40% often or very often (only 7% never) |

Limit: it is a convenience sample (we asked students we know), not a random sample.

## Our solution

SDU Fast is a web app for three real places on campus: **Belka Food**, **Red Coffee** and **Doner House** (107 real menu items).

- A **student** orders and pays before the break. Then they pick up the food at the counter with a **QR code**, without a queue.
- A **teacher** can pick up the food too, or ask for **delivery to their room** (172 SDU rooms).
- The **kitchen** sees new orders, changes the status and scans the QR code. Then the status becomes **Picked Up**.

## Main features

| Feature | How it works |
|---|---|
| Sign in in 3 steps | Role (student / teacher) → university ID → first and last name. The ID format is checked. |
| Menu and search | 3 places, 25 categories, 107 items, sizes and prices. Search works in all menus. |
| Three languages | Kazakh, Russian, English (UTF-8). |
| Cart and payment | Card (demo) or Apple / Google Pay (demo). Only the last 4 digits of a card are saved. |
| Role rule in the database | A trigger blocks delivery for students, even if someone skips the interface. |
| One transaction per order | Order, items, stock and payment are saved together. If one step fails, nothing is saved. |
| Signed QR code | `SFP1:<order>:<random secret>:<signature>`. The signature is HMAC-SHA256, so a changed or home-made QR code is rejected. A second scan is rejected too. |
| Kitchen tab (staff PIN) | Order board, status changes, QR scanner (camera, photo or typed code). |
| Excel import | Menu and rooms are loaded from Excel. Empty and double rows are skipped and shown in an import report. |
| Database tab (staff PIN) | All tables, the full schema, an SQL console with ready reports, download as a `.sqlite` file (backup). |
| Phone design | Mobile-first layout with CSS media queries. |

## How to run

- **Online:** open the live demo link above. The QR camera works only on HTTPS, and GitHub Pages gives HTTPS.
- **On your computer:** download `index.html` and open it in Chrome or Edge. The first time you need internet, because the SQLite engine (sql.js) is loaded from a CDN.

**Demo accounts** (no password in this demo):

| Role | ID | Name |
|---|---|---|
| Student | 220103001 | Aruzhan Sarsenova |
| Student | 230107045 | Dias Nurlanov |
| Teacher | T1001 | Askar Bekov |
| Teacher | T1002 | Aigerim Tulegenova |

Staff PIN for the Kitchen and Database tabs: `2026`.

## How it is built

| Part | Technology |
|---|---|
| Interface | HTML, CSS, JavaScript (no framework), DOM |
| Database | SQLite in the browser with sql.js (SQLite compiled to WebAssembly) |
| Saving data | The whole database is saved to `localStorage` after every change |
| Excel import | SheetJS |
| QR codes | QR generator and scanner libraries, HMAC-SHA256 signature |
| Hosting | GitHub Pages (static hosting, HTTPS) |

Everything runs inside the browser: interface → app logic → SQLite → localStorage. There is no separate server.

## Database

12 tables: `Users`, `Restaurants`, `Categories`, `MenuItems`, `ItemVariants`, `Rooms`, `Orders`, `OrderItems`, `Payments`, `OrderStatusLog`, `AppSettings`, `Favorites`. There are also 2 triggers and 5 indexes.

- [`database/schema.sql`](database/schema.sql) — all `CREATE TABLE` and `CREATE TRIGGER` statements, the same as in the app.
- [`database/queries.sql`](database/queries.sql) — 12 SQL queries that answer real questions (best-selling items, revenue per place, cycle time KPI, pickup log and more). All of them were run on the demo database.
- [`database/sdu-fast-demo.sqlite`](database/sdu-fast-demo.sqlite) — the demo database (menu, rooms, 4 demo users, 6 demo orders). You can open it with any SQLite tool.

Some design choices:

- `OrderItems` is a separate table, because one order has many items and one item is in many orders (many-to-many).
- The price is copied into `OrderItems.unit_price`, so old orders stay correct if the menu price changes later.
- All queries with user data use parameters (`?`), so SQL injection does not work.

## Testing

| Test | Expected result | Result |
|---|---|---|
| Student ID with 5 digits | Error message, no sign in | Passed |
| Student chooses delivery | Not allowed (interface and database trigger) | Passed |
| Order more portions than in stock | Error, nothing is saved (rollback) | Passed |
| Wrong card number or old expiry date | Error message, no order | Passed |
| Items from two places in one order | Not allowed | Passed |
| QR code with a changed order number | Signature does not match, rejected | Passed |
| Same QR code scanned two times | Second scan rejected (already Picked Up) | Passed |
| Refresh the page after an order | The order is still there | Passed |
| Import Excel with empty and double rows | Bad rows skipped, shown in the import report | Passed |

## Limits and future work

- The data lives in one browser. For real use we need a server and a shared database in the cloud, so the student's phone and the kitchen use the same data.
- Sign in with the SDU account and two-factor authentication.
- Real online payment through a bank.
- Delivery for students to fixed points (library, Wi-Fi Zone): 26% of students in our survey want it.
- Demand forecast (how many portions to cook) with machine learning, using the order history.

## Repository

```
index.html                  the app (one file)
database/schema.sql         database structure
database/queries.sql        12 SQL queries
database/sdu-fast-demo.sqlite
data/menu.xlsx              source menu (3 places, 107 items)
data/classrooms.xltx        source list of SDU rooms
data/survey-results.csv     our survey: 72 SDU students, 10 questions
docs/er-diagram.png         ER diagram
docs/SDU Fast Research Paper.docx
docs/survey-screenshots.pdf
```

## Research we used

- Muhammedh, A. I. M., Padmakumar, D., & Shanmugam, K. (2021). eFood Hub: Cashless online canteen ordering system for APU students & lecturers. *Journal of Applied Technology and Innovation, 5*(2), 78–84.
- Wong, C.-C., Chong, L.-Y., Chong, S.-C., & Law, C.-Y. (2023). QR food ordering system with data analytics. *Journal of Informatics and Web Engineering, 2*(2), 249–272. https://doi.org/10.33093/jiwe.2023.2.2.18
