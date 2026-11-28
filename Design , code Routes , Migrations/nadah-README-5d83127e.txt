<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:10233F,100:1B3A63&height=200&section=header&text=Nadah%20API&fontSize=60&fontColor=ffffff&desc=QR%20car%20contact%20API%20/%20Laravel%2012&descAlignY=58&descSize=18" width="100%" alt="Nadah API"/>

A QR sticker on the car, and a way to reach the owner without ever showing his number.

![Laravel](https://img.shields.io/badge/Laravel-12-FF2D20?style=for-the-badge&logo=laravel&logoColor=white)
![PHP](https://img.shields.io/badge/PHP-8.2%2B-777BB4?style=for-the-badge&logo=php&logoColor=white)
![Sanctum](https://img.shields.io/badge/Sanctum-Auth-10233F?style=for-the-badge&logo=laravel&logoColor=white)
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

## Tech stack

| Layer | Technology |
|---|---|
| Framework | Laravel 12 (PHP 8.2+) |
| Auth | Laravel Sanctum bearer tokens |
| Queue | Database queue for push, WhatsApp and the escalation job |
| Tests | Pest |
| Messaging | WhatsApp Cloud API (driver stubbed for now) |
| Push | FCM (driver stubbed for now) |

---

## Getting started

### Requirements

- PHP 8.2 or newer with the usual Laravel extensions
- Composer
- MySQL, or SQLite for a quick run

### Install

```bash
composer install
cp .env.example .env
php artisan key:generate
php artisan migrate --seed
```

Generate a batch of sticker codes (they come out unassigned, ready for printing):

```bash
php artisan nadah:stickers:generate 10
```

Run it:

```bash
php artisan serve
php artisan queue:work      # push, WhatsApp, and the 10-minute escalation
```

### Tests

```bash
./vendor/bin/pest
```

All 31 tests should pass. The suite runs on SQLite, so it does not touch your dev database.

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
