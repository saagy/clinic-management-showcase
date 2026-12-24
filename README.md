# Clinic Management App

[![CI](https://github.com/saagy/clinic-management-showcase/actions/workflows/ci.yml/badge.svg)](https://github.com/saagy/clinic-management-showcase/actions/workflows/ci.yml)

A production app that runs a multi-branch physical therapy clinic: booking, patient records, treatment programs, billing and doctor pay. It works on desktop and phone, in light and dark mode.

Built with **Flutter**, **Riverpod** and **PostgreSQL (Supabase)**. In use by clinic staff since December 2026.

![A day's schedule at one branch: each patient, their services, doctor and arrival](docs/images/schedule.webp)

> The full source is private because it belongs to a working clinic. This repository shows the product, explains the main engineering decisions and includes [runnable code from the app](#run-the-code). Every patient, doctor and amount in the screenshots is made up.

## At a glance

| | |
| --- | --- |
| **App** | 107,000 lines of Dart in 1,015 files, not counting generated code |
| **Database** | 58 tables, all with row-level security; 122 access policies; 158 versioned migrations |
| **Tests** | 244 Dart test files and 66 SQL test scripts |
| **Roles** | Reception, head reception, doctors, consultants, technicians and the administrator |

## The product

### Booking built around the day

A visit can combine services that need different doctors and machines. Reception ticks the services, and the app suggests times that fit everyone. Conflicts are shown as warnings and rarely block, because clinics double-book on purpose.

![Booking a visit with two services placed on the day grid](docs/images/booking.webp)

### Money that adds up

Invoices, packages, refunds and discounts feed branch reports and doctor pay. Paid sessions are counted per branch and used up at check-in.

![Payments and refunds for one month, with totals by payment method](docs/images/payments.webp)

<details>
<summary><strong>More screens</strong>: the board, doctor pay, a patient, dark mode</summary>

**The board**: every doctor and machine, side by side

![The board for one day](docs/images/board.webp)

**Doctor pay**: worked out from completed sessions, then approved

![Doctor pay for one month](docs/images/doctor-pay.webp)

**A patient's record**

![A patient's record with contact details, sessions left and the next visit](docs/images/patient.webp)

**A doctor's day, in dark mode**

![A doctor's schedule in dark mode](docs/images/doctor-dark.webp)

</details>

### The same app on a phone

<p>
  <img src="docs/images/phone-schedule.webp" width="300" alt="The day's schedule on a phone">
  <img src="docs/images/phone-patient.webp" width="300" alt="A patient's record on a phone">
</p>

## Architecture

```mermaid
flowchart LR
    subgraph App["Flutter app"]
        UI[Screens] --> State[Riverpod providers]
        State --> Repo[Repositories]
    end
    Repo --> DB[("PostgreSQL<br/>access rules and transactions")]
    Repo --> Edge[Edge Function]
    Edge --> R2[("Private file storage<br/>Cloudflare R2")]
```

Each feature is split into presentation, domain and data layers. Screens never talk to the database directly, and every repository call returns a typed `Result`, so failures have to be handled.

## Engineering decisions

**The database decides who can do what.** The app hides actions a person can't take, but PostgreSQL enforces the rules through row-level security and permission-checked functions. A modified client gains nothing.

**Related changes happen together or not at all.** Checking a patient in updates the visit, the session balance and the history in one transaction. The app never reads a balance, changes it and writes it back.

**Advice rather than walls.** Clinics bend their own rules every day. The app warns about a busy doctor or a missing shift, then lets reception carry on.

**Two languages in one search.** Staff type names in English or Arabic, and one Arabic name can be spelled several ways. Search treats those spellings as equal, and reads phone numbers however they are typed.

**Practice without risk.** Staff train on a separate copy with made-up patients that resets every night. Real data is backed up nightly, encrypted, and test-restored.

## Case study: a search that got slower with every patient

Load testing with thousands of made-up patients showed a phone search taking **25 seconds**. The server stops any request at 8, so the search would eventually have failed as the clinic grew. The rewrite brought it down to **0.3 seconds**, with the same results.

[Read how it was found, fixed and checked](docs/search-performance.md)

## Run the code

This is code from the app, made to run on its own.

| Path | What it is |
| --- | --- |
| [`lib/src/patient_query.dart`](lib/src/patient_query.dart) | Patient search rules, for lists filtered on the device |
| [`sql/patient_match_rank.sql`](sql/patient_match_rank.sql) | The same rules in PostgreSQL |
| [`cases/patient_search.json`](cases/patient_search.json) | One set of cases that both versions must pass |
| [`lib/src/grid_lanes.dart`](lib/src/grid_lanes.dart) | Lays out overlapping bookings side by side |

With the [Dart SDK](https://dart.dev/get-dart) 3.10 or later:

```sh
dart pub get
dart test
```

With [Node.js](https://nodejs.org) 22 or later (PostgreSQL runs in memory, so there is nothing to install or set up):

```sh
npm ci
npm test
npm run bench
```

## Tech stack

| Area | Tools |
| --- | --- |
| App | Flutter, Dart, Riverpod, Freezed, GoRouter |
| Backend | PostgreSQL, Supabase Auth, Edge Functions (TypeScript) |
| Files | Cloudflare R2, PDF documents in English and Arabic |
| Delivery | GitHub Actions, Firebase Hosting, Sentry |

## Author

**Sagy Tamer** · [LinkedIn](https://www.linkedin.com/in/sagy-tamer/) · [GitHub](https://github.com/saagy)

Happy to walk through the private code in an interview.

© 2026 Sagy Tamer. Shared for viewing and evaluation; please ask before reusing.
