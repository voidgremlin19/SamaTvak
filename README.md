# SamaTvak Backend API

SamaTvak is a cycle-aware skin monitor backend. It places scan numbers on the user's cycle day, compares redness and shine with her baseline, and returns `use` / `pause` / `swap` calls for products she owns. After two qualifying cycles it builds a personal flare curve and warns before her usual flare window.

This repo contains the Dart API, its pure Dart rules engine, and the Flutter client in `app/`.

## Repository layout

- `backend/`: Dart HTTP API (Shelf, SQLite, PBKDF2 auth, local rules engine)
- `packages/ritu_engine/`: cycle math, baseline z-scores, product rules, personal curve and flare warnings
- `app/`: Flutter client (iOS, Android, web) using the API; photos are analysed on-device and only numeric scan readings are uploaded
- `PRODUCT.md` and `CONTEXT.md`: product brief and engineering context
- `pilot/`, `functions/`: standalone prototypes not used by the API

## Requirements

- Dart SDK 3.6+ for `backend/` (engine supports Dart 3.0+)
- SQLite, loaded by the `sqlite3` package
- Flutter SDK for `app/`

## Quick start

```bash
cd backend
dart pub get
JWT_SECRET='replace-with-a-long-random-secret' dart run bin/server.dart
```

The server listens on `http://localhost:8080` by default. Health check:

```bash
curl -s http://localhost:8080/health
# {"ok":true,"service":"samatvak-backend","schemaVersion":2}
```

Register with seeded cycle history and products:

```bash
curl -s -X POST http://localhost:8080/v1/auth/register \
  -H 'content-type: application/json' \
  -d '{
    "email": "demo@example.com",
    "password": "correct-horse-battery",
    "name": "Demo",
    "cycleLength": 28,
    "periodLength": 5,
    "breakoutWeek": "before_period",
    "periodStarts": ["2026-10-05", "2026-11-02", "2026-11-30"],
    "products": [
      {"name": "Retinoid", "productClass": "retinoid", "isActive": true},
      {"name": "BHA toner", "productClass": "bha", "isActive": true},
      {"name": "Barrier cream", "productClass": "barrier_moisturizer"}
    ]
  }'
```

Use the returned `token` as `Authorization: Bearer <token>`.

## Flutter app

Run the backend first, then:

```bash
cd app
flutter pub get
flutter run --dart-define=RITU_API_URL=http://localhost:8080
```

- The app defaults to `http://10.0.2.2:8080` on the Android emulator and `http://localhost:8080` elsewhere. Override with `--dart-define=RITU_API_URL=...`.
- `app/` requests camera and photo-library access for scans. The photo is analysed locally into numeric zone readings and discarded; only those numbers and quality fields are sent to `POST /v1/scans`.
- iOS usage descriptions live in `app/ios/Runner/Info.plist`. Android declares camera/internet permissions and allows cleartext HTTP only for localhost, 127.0.0.1, and 10.0.2.2.
- Head pose is measured from the eye positions, and colour cast from low-chroma bright eye pixels. A normal, well-lit frontal face photo passes the scan gates.
- The app follows the phone's light/dark setting. Both palettes live in `app/lib/theme/ritu_theme.dart` (`RituPalette` via `context.ritu`).
- Daily reminders are local device notifications at 09:00 device time. They need no account or push service. Android and iOS ask for notification permission when the user turns reminders on.
- Web build: `cd app && flutter build web`.

## Configuration

| Environment variable | Default | Notes |
| --- | --- | --- |
| `DATABASE_PATH` | `data/samatvak.db` | SQLite file path; parent directories are created |
| `JWT_SECRET` | `dev-only-samatvak-secret-change-me` | Always set a strong secret outside local development |
| `PORT` | `8080` | Integer `1..65535`; invalid values fall back to `8080` |
| `TOKEN_TTL_DAYS` | `30` | Positive integer; invalid values fall back to `30` |
| `PBKDF2_ITERATIONS` | `120000` | Integer `>= 1000`; invalid values fall back to `120000` |

## Tests and checks

```bash
cd backend && dart analyze && dart test
cd ../packages/ritu_engine && dart analyze && dart test
cd ../app && flutter analyze && flutter test
```

**67 backend tests**, **25 engine tests**, and **11 Flutter app tests** pass. Backend tests cover auth, profile/export/delete, cycle/calendar, products/logs, scan gates, user isolation, Today/curve/safety, migration, and request limits. App tests cover on-device image analysis, API-backed controller/screens, and navigation flows.

## API conventions

- Request and response bodies are JSON (`content-type: application/json`), using camelCase fields.
- Dates are `YYYY-MM-DD`; timestamps are ISO-8601. `takenAt` needs an explicit offset or `Z`.
- Authenticated routes require `Authorization: Bearer <token>`. Logout, password change, and account deletion invalidate old tokens via `token_version`.
- Successful creates return `201`; idempotent period/log upserts return `200` when the record already exists.
- Errors use `{"error":{"code":"...","message":"..."}}`.
- Responses include permissive CORS headers (`access-control-allow-origin: *`) and `cache-control: no-store`. `OPTIONS` returns `204`.
- Request bodies are capped at **64 KiB** (`payload_too_large`, HTTP `413`); invalid JSON or non-UTF-8 bodies return `400`.
- Unknown paths or methods return a JSON `404`.
- All resource queries are scoped to the authenticated user; another user's IDs behave as not found.

## Endpoints

### Public

| Method | Path | Purpose |
| --- | --- | --- |
| `GET` | `/health` | Liveness and schema version |
| `POST` | `/v1/auth/register` | Create account, seed period starts and products, return token |
| `POST` | `/v1/auth/login` | Return token and user |

### Account and profile (auth required)

| Method | Path | Purpose |
| --- | --- | --- |
| `POST` | `/v1/auth/logout` | Invalidate existing tokens (`204`) |
| `GET` | `/v1/auth/me` | Current user |
| `GET` | `/v1/profile` | Current user profile |
| `PATCH` | `/v1/profile` | Update name, skin/cycle settings, reminders, meme preference |
| `POST` | `/v1/profile/password` | Verify `currentPassword`, set `newPassword`, return fresh token |
| `GET` | `/v1/profile/export` | Export profile, periods, products, scans, logs, saved calls |
| `DELETE` | `/v1/profile` | Delete account and cascade all data (`204`) |

Registration fields: `email`, `password` (8-128 chars), optional `name`, `skinType` (`Oily|Dry|Combination|Sensitive`), `cycleLength` (15-60, default 28), `periodLength` (1-15, default 5), `hormonalContraception`, `breakoutWeek` (`before_period|during|ovulation|none`), `remindersEnabled`, `enableFunMemes`, `lastPeriodStart`, `periodStarts` (dates or `{startedOn|periodStart, source}` with `source` `user|seed`), and `products` (max 20). Period dates cannot be in the future; duplicates are dropped.

### Cycle, calendar, products, logs

| Method | Path | Notes |
| --- | --- | --- |
| `GET` | `/v1/cycle?date=` | Cycle snapshot: day, phase, confidence, late flag, prediction |
| `GET` | `/v1/periods` | Logged starts, predicted future starts, effective cycle length |
| `POST` | `/v1/periods` | Add `{startedOn, source?}`; duplicate date returns existing record with `200` |
| `DELETE` | `/v1/periods/<id>` | Remove a logged period start |
| `GET` | `/v1/calendar?year=&month=` | Logged period days, predicted period days, per-day cycle placement |
| `GET` | `/v1/products` | List owned products |
| `POST` | `/v1/products` | Create product |
| `GET` | `/v1/products/<id>` | Fetch product |
| `PATCH` | `/v1/products/<id>` | Partial update (atomic validation) |
| `DELETE` | `/v1/products/<id>` | Delete product |
| `GET` | `/v1/logs?from=&to=&limit=` | List daily logs (limit default 100, max 500) |
| `POST` | `/v1/logs` | Upsert log for `loggedOn` (default today) |
| `GET` | `/v1/logs/<date>` | Fetch log for a date |
| `DELETE` | `/v1/logs/<date>` | Delete log for a date |

Product fields: `name` (1-80), `productClass` (`cleanser`, `bha`, `aha`, `scrub`, `retinoid`, `moisturizer`, `heavy_moisturizer`, `barrier_moisturizer`, `ceramide`, `sunscreen`, `vitamin_c`, `spot_treatment`, `other`), `actives` (up to 200), `isActive`, optional `startedOn` (not future, after 1899).

Log fields: `loggedOn` (optional date, not future), `kind` (`new_product|stress|breakout|nothing`), `note` (optional, up to 280).

### Scans and Today

| Method | Path | Notes |
| --- | --- | --- |
| `POST` | `/v1/scans` | Store a completed on-device scan result (numeric payload only) |
| `GET` | `/v1/scans?from=&to=&accepted=&limit=&offset=` | List scans, newest date/time first; `limit` max 500 |
| `GET` | `/v1/scans/<id>` | Fetch scan |
| `DELETE` | `/v1/scans/<id>` | Delete scan |
| `GET` | `/v1/today?date=` | Evaluate products, persist daily calls, return plan and curve snapshot |
| `GET` | `/v1/curve?date=` | Personal curve, warning, aggregates, cycle summaries, safety flag |
| `GET` | `/v1/calls?from=&to=&limit=` | Persisted daily plan calls; `limit` max 1000 |
| `POST` | `/v1/phrase` | Generate deterministic canned wording from validated inputs (`/phrase` alias) |

Scan request shape:

```json
{
  "takenAt": "2026-12-26T09:15:00+05:30",
  "takenOn": "2026-12-26",
  "zones": {
    "tZone": {"rednessAStarMean": 12.4, "shineFraction": 0.22},
    "leftCheek": {"rednessAStarMean": 10.8, "shineFraction": 0.18},
    "rightCheek": {"rednessAStarMean": 11.2, "shineFraction": 0.19}
  },
  "quality": {
    "faceCentered": true,
    "poseDegrees": 3.0,
    "lightingOk": true,
    "sharpness": 0.85,
    "makeupWorn": false,
    "colorCastDelta": 2.0,
    "colorStats": {
      "meanL": 62.0, "meanA": 12.0, "meanB": 14.0,
      "scleraL": 70.0, "scleraA": 4.0, "scleraB": 8.0
    }
  },
  "note": "optional, up to 280 chars"
}
```

- The API stores numbers only; there are no photo upload endpoints or columns.
- Rejection reasons: `face_not_centered`, `head_pose` (>10 deg), `lighting`, `sharpness` (<0.4), `makeup_worn`, `color_cast` (>10), `color_band` (first accepted scan anchor, max CIELAB delta >8). Rejected scans persist with `accepted: false` and `rejectionReasons`.
- The first accepted scan sets the color anchor. Z-scores appear once 7 accepted scans (including current) are in the rolling 14-scan window.
- `takenOn` overrides the local day derived from `takenAt`.
- `GET /v1/today` replaces that day's saved calls in one transaction. `line` is deterministic canned text.

## Rules implemented

- Safety first: high redness (`rednessZ >= 1.5` with at least two zones up) pauses actives; barrier care stays steady. 14 consecutive days of high redness sets `seeDoctor`.
- Phase rules use the effective cycle length, with ovulation 13 days before the next period. Hormonal contraception uses scan-only mode.
- One new active at a time; `startedOn` within the last 14 days counts as new.
- `breakoutWeek` seeds a warning offset: `before_period` D-5, `during` D-0, `ovulation` D-13; `none` waits for the curve.
- The personal curve needs two finished cycles with 10+ scored accepted scans each. It estimates the usual flare offset and warns two days early.
- Copy is cosmetic observation, not diagnosis or treatment.

## Privacy and data model

- SQLite schema v2 includes a v1-v2 migration. Tables: users, period starts, products, scans, daily logs, saved calls.
- Passwords use PBKDF2-HMAC-SHA256; tokens are HS256 JWTs invalidated by `token_version`.
- `/v1/profile/export` returns all user data; `DELETE /v1/profile` cascade-deletes it.
- The backend makes no third-party calls.

## Optional prototypes

```bash
# Concierge pilot analysis (Python, optional Pillow; --demo generates synthetic users)
python3 pilot/analyze_pilot.py --demo --out pilot/out

# Experimental Node/Gemini wording prototype (not used by the Dart backend)
cd functions
npm install
npm run check
```
