<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:10233F,100:1B3A63&height=200&section=header&text=Nadah%20API&fontSize=60&fontColor=ffffff&desc=QR%20car%20contact%20API%20/%20Laravel%2012&descAlignY=58&descSize=18" width="100%" alt="Nadah API"/>

A QR sticker on the car, and a way to reach the owner without ever showing his number.

![Laravel](https://img.shields.io/badge/Laravel-12-FF2D20?style=for-the-badge&logo=laravel&logoColor=white)
![PHP](https://img.shields.io/badge/PHP-8.2%2B-777BB4?style=for-the-badge&logo=php&logoColor=white)
![MySQL](https://img.shields.io/badge/MySQL-8-4479A1?style=for-the-badge&logo=mysql&logoColor=white)
![Sanctum](https://img.shields.io/badge/Sanctum-Auth-10233F?style=for-the-badge&logo=laravel&logoColor=white)
![Postman](https://img.shields.io/badge/Postman-Collection-FF6C37?style=for-the-badge&logo=postman&logoColor=white)
![Tests](https://img.shields.io/badge/Tests-31%20passing-2FB98B?style=for-the-badge&logo=pest&logoColor=white)

</div>

---

## What it is

Someone finds a car blocking the gate, or a flat tyre, or a headlight left on. There is a sticker on the windscreen with a QR code. He scans it and a page opens in the browser: no app, no account, no login. He picks the reason, adds a note if he wants, and sends.

The owner gets the alert as a push notification and on WhatsApp, and answers with one tap.

<p dir="rtl" align="right"><b>جاي دلوقتي</b> &nbsp;·&nbsp; <b>٥ دقايق</b> &nbsp;·&nbsp; <b>مش موجود</b></p>

If he does not answer within 10 minutes, the alert escalates to his emergency contacts in the order he set.

The visitor never sees the plate number, the owner's name, or the owner's phone. That is the whole product, and the API is built around it.

This repository is the backend only. The Flutter app and the browser dashboard live elsewhere.

---

## Features

| Feature | What it does |
|---|---|
| **Scan to alert** | One visitor page per sticker code, preset reasons by vehicle type, optional note |
| **Owner reply** | One-tap replies from the app or from WhatsApp; the first reply stops the countdown |
| **10-minute escalation** | A queued job walks the owner's emergency contacts in order if nobody answers |
| **Vehicles** | Six vehicle types, optional plate, separate toggles for showing the model and the plate prefix |
| **Stickers** | Generated in batches, unassigned until the owner scans and activates them |
| **Privacy by default** | No plate, no name, no number to the visitor; reveal-after-10-minutes stays off unless the owner turns it on |
| **Consent** | WhatsApp contact for visitors and owners needs explicit consent before anything is sent |
| **Tests** | 31 Pest tests covering the alert flow, the privacy rules and the escalation |

---

## Tools you need before you start

Everything below runs on Windows, macOS or Linux. The notes are written for Windows because that is where it was built.

| Tool | Why you need it | Download |
|---|---|---|
| **PHP 8.2 or newer** | Runs Laravel. 8.2 is the minimum; 8.3 works fine | [php.net/downloads](https://www.php.net/downloads) |
| **Composer** | Installs the PHP packages | [getcomposer.org/download](https://getcomposer.org/download/) |
| **MySQL 8 or MariaDB** | The database. XAMPP ships both PHP and MySQL if you prefer one installer | [dev.mysql.com/downloads](https://dev.mysql.com/downloads/) or [apachefriends.org](https://www.apachefriends.org/download.html) |
| **Git** | Clones the repository | [git-scm.com/download/win](https://git-scm.com/download/win) |
| **Postman** | Tests the endpoints without writing a client | [postman.com/downloads](https://www.postman.com/downloads/) |
| **A code editor** | VS Code, PhpStorm, anything you like | your choice |

### Installing PHP and Composer on Windows

**PHP.** If you use XAMPP, PHP is already inside the XAMPP folder, for example `E:\xampp\php`.

Add that folder to `PATH` so the terminal can find `php`. For the current Git Bash window only:

```bash
export PATH="/e/xampp/php:$PATH"
```

To make it permanent, add `E:\xampp\php` to *Environment Variables -> System variables -> Path*, then open a new terminal.

**Composer.** Install it, then close and reopen your terminal so it picks up the new path.

**Check all four** are visible from the terminal:

```bash
php -v
composer -V
git --version
mysql --version
```

`php -v` must print 8.2 or newer. If it prints an older version, the `PATH` is pointing at the wrong PHP.

> Tip: if you have more than one PHP installed (XAMPP, Laragon, php.net), run `which php` (Git Bash) or `where php` (CMD) to see which one wins.

---

## After cloning: step by step

### 1. Clone the repository

```bash
git clone <repo-url> nadah-api
cd nadah-api
```

Replace `<repo-url>` with the repository address once it is published.

### 2. Install the PHP packages

```bash
composer install
```

This reads `composer.lock` and installs the exact versions the project was tested with.

### 3. Create your environment file

```bash
cp .env.example .env
php artisan key:generate
```

On CMD or PowerShell the copy command is `copy .env.example .env`.

### 4. Create the database

In phpMyAdmin, or in the MySQL console:

```sql
CREATE DATABASE nadah CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```

Then open `.env` and point it at that database:

```env
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=nadah
DB_USERNAME=root
DB_PASSWORD=
```

Leave `QUEUE_CONNECTION=database`. The escalation job needs a real queue; with `sync` the 10-minute timer never fires.

### 5. Build the tables and load the seed data

```bash
php artisan migrate --seed
```

### 6. Generate sticker codes

```bash
php artisan nadah:stickers:generate 10
```

The command prints unassigned codes, ready to be printed on stickers. Nothing works without at least one code.

### 7. Start the API

```bash
php artisan serve
```

It listens on `http://127.0.0.1:8000`. Use `--port=8001` if that port is taken.

### 8. Start the queue worker, in a second terminal

```bash
php artisan queue:work
```

Keep it running. It sends the push and WhatsApp jobs and runs the 10-minute escalation.

### 9. Check that everything works

```bash
./vendor/bin/pest
```

All 31 tests should pass. The suite runs on an in-memory SQLite database, so it never touches your dev database.

You now have a working API. A visitor page is at `http://127.0.0.1:8000/s/<code>` using one of the codes from step 6.

---

## Everyday commands

| Task | Command |
|---|---|
| Start the API | `php artisan serve` |
| Start the queue | `php artisan queue:work` |
| Run the tests | `./vendor/bin/pest` |
| Rebuild the database from scratch | `php artisan migrate:fresh --seed` |
| New sticker codes | `php artisan nadah:stickers:generate 10` |
| List every route | `php artisan route:list` |
| Clear caches after editing `.env` | `php artisan config:clear` |

---

## Testing with Postman

The collection is in `docs/Nadah-API.postman_collection.json`: 28 requests in two folders, Visitor (7) and Owner (21).

Import it either way:

1. Rename the file to `Nadah-API.postman_collection.json` and use **Import → File**, or
2. Open **Import → Paste Raw Text** and paste the file contents. This works without renaming.

The collection has variables for `base_url` (`http://127.0.0.1:8000`), `token`, `vehicle_id`, `sticker_code`, `public_code`, `alert_id`, `alert_token` and `contact_id`, and it fills them as you go: Register and Login save the token, Create vehicle saves the vehicle id, Send alert saves the alert id and token, Add contact saves the contact id.

Suggested order:

1. Owner → **Register** (the token is saved automatically)
2. Owner → **Create vehicle** (saves `vehicle_id`)
3. Run `php artisan nadah:stickers:generate 5` and paste a code into `sticker_code`
4. Owner → **Activate sticker**
5. Copy the same code into `public_code`, then Visitor → **Scan page**
6. Visitor → **Send alert** (saves `alert_id` and `alert_token`)
7. Owner → **List alerts**, then **Reply**
8. Visitor → **Alert status** to see the reply and the time left

The webhook request needs a valid `X-Hub-Signature-256`, so it answers 403 in Postman unless you compute the HMAC. Its description explains this.

A visual map of every folder and request is in `docs/Nadah-API-Map.png`.

---

## API documentation

The routes are documented from the code with [Scramble](https://scramble.dedoc.co/installation). Install it once:

```bash
composer require dedoc/scramble
```

Then with `php artisan serve` running:

- `http://127.0.0.1:8000/docs/api` — browsable documentation
- `http://127.0.0.1:8000/docs/api.json` — the OpenAPI file

---

## Endpoints

### Visitor, no account and no app

| Method | Path | What it does |
|---|---|---|
| `GET` | `/s/{code}?r=flat_tire` | Vehicle card (no plate, no owner info) plus the reason list |
| `POST` | `/s/{code}/alerts` | Send an alert: `{reason_key, note?, visitor_whatsapp?, consent?}` returns `{alert_id, token, escalate_at, whatsapp_ref}` |
| `GET` | `/s/alerts/{id}/status` | Status, messages and time left, with header `X-Alert-Token` or `?token=` |
| `GET` | `/s/alerts/{id}/whatsapp-link` | A `wa.me` link to Nadah's business chat carrying the alert reference |
| `GET` / `POST` | `/webhooks/whatsapp` | Meta webhook, signature-checked |

### Owner, Sanctum bearer token

| Method | Path | What it does |
|---|---|---|
| `POST` | `/api/auth/register`, `/api/auth/login` | Sign up, sign in |
| `GET` | `/api/me` | Current owner |
| `GET` / `POST` | `/api/vehicles` | List, add |
| `PATCH` / `DELETE` | `/api/vehicles/{id}` | Edit, remove |
| `POST` | `/api/vehicles/{id}/park` | Parked toggle |
| `POST` | `/api/stickers/{code}/activate` | Activate a sticker by scanning it |
| `GET` | `/api/alerts`, `/api/alerts/{id}` | Alert list and one alert |
| `POST` | `/api/alerts/{id}/reply` | Reply with `{reply_key}` or free text |
| `GET` / `PATCH` | `/api/settings` | Channels, quiet hours, reveal-after-timeout |
| `GET` / `POST` / `DELETE` | `/api/contacts` | Emergency contacts and their order |
| `POST` | `/api/device-tokens` | Register an FCM token |
| `GET` | `/api/vehicle-types`, `/api/reasons?vehicle_type=` | Lookup data for the app |

Registration is `/api/auth/register`, not `/api/register`.

---

## Privacy rules, enforced in code

These are not guidelines. Each one has a test behind it.

- The visitor never sees the full plate, the owner's name or the owner's number. The plate prefix, letters only, appears only if the owner turned it on.
- The owner's number is not revealed after the 10-minute timeout by default. It happens only if the owner sets `reveal_after_timeout`.
- WhatsApp contact needs consent from the person being contacted. A visitor's WhatsApp reply works only inside the 24-hour window he opened by messaging Nadah's chat; outside it, the browser reply still works and the WhatsApp message is skipped.
- The first owner reply, from the app or from WhatsApp, stops the escalation.
- Notes containing phone numbers or links are rejected.
- Rate limit: 3 alerts per 10 minutes per device per sticker.

---

## Database

The schema covers accounts, vehicles, stickers, alerts, alert messages, settings, emergency contacts, device tokens, ad placements, partner directory entries and sticker orders, with foreign keys and indexes on the paths the API actually queries.

The ER diagram and the endpoint sheet are in **Nadah-ERD-API-AR.pdf**.

---

## Project structure

```text
nadah-api
├── app
│   ├── Console/Commands/GenerateStickers.php   # php artisan nadah:stickers:generate
│   ├── Http/Controllers
│   │   ├── Owner/          # auth, vehicles, stickers, alerts, settings, contacts
│   │   ├── Visitor/        # scan page, send alert, status, WhatsApp link
│   │   └── Webhook/        # Meta webhook
│   ├── Jobs/               # EscalateAlert, SendPush, SendWhatsAppToOwner
│   ├── Models/             # 19 models: User, Vehicle, Sticker, Alert, Reason, ...
│   └── Services/           # VehicleCard, ReplyService, WhatsAppChannel
├── config/nadah.php        # escalation window, rate limits, WhatsApp driver
├── database
│   ├── migrations/2026_11_28_180000_nadah_core_tables.php
│   └── seeders/DatabaseSeeder.php              # vehicle types, reasons, their links
├── docs
│   ├── Nadah-API.postman_collection.json
│   └── Nadah-API-Map.png
├── routes/api.php          # owner endpoints, visitor /s pages and the webhook
├── tests                   # Pest: VisitorFlowTest, OwnerApiTest
└── .env.example
```

---

## Troubleshooting

| What you see | Why | Fix |
|---|---|---|

| Postman says *invalid format* | The URL field holds only the query string, like `?name=...` | Put the full address: `http://127.0.0.1:8000/api/auth/register` |
| 401 on `/api/me` | No token sent | Authorization → Bearer Token, with the token from Register or Login |
| 403 on the WhatsApp webhook | Signature check | Compute `X-Hub-Signature-256` with the app secret; not needed for local testing |
| Alerts never escalate | The queue worker is not running | `php artisan queue:work` in a second terminal |
| `SQLSTATE[HY000] [2002] Connection refused` | MySQL is not running | Start MySQL in XAMPP or as a service |
| `Address already in use` | Port 8000 is taken | `php artisan serve --port=8001` |
| Config changes are ignored | Laravel cached the old values | `php artisan config:clear` |

---

## Not in this repository yet

- WhatsApp Cloud API and FCM drivers. The interfaces are there; the drivers log for now, credentials pending.
- Sticker store and orders, ad serving, partner directory endpoints. The tables exist, the controllers do not.
- Admin endpoints for the dashboard: users, alerts, orders, sponsors, partners.
- The Flutter app and the web dashboard.

---

## Contact

<div align="center">

[![Email](https://img.shields.io/badge/Email-0x15b3f@gmail.com-D14836?style=for-the-badge&logo=gmail&logoColor=white)](mailto:0x15b3f@gmail.com)
[![WhatsApp](https://img.shields.io/badge/WhatsApp-+201016283173-25D366?style=for-the-badge&logo=whatsapp&logoColor=white)](https://wa.me/201016283173)
[![GitHub](https://img.shields.io/badge/GitHub-0x15b3f-181717?style=for-the-badge&logo=github&logoColor=white)](https://github.com/0x15b3f)

</div>

<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:10233F,100:1B3A63&height=110&section=footer" width="100%" alt="footer"/>

</div>
