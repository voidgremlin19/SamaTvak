# SamaTvak Context

**Updated:** 28 Dec 2026  
**Current phase:** backend and Flutter app integration implemented and tested; production hardening remains.

## Product

SamaTvak is a cycle-aware skin monitor. Daily scan numbers are placed on the user's cycle day, scored for redness/shine against her own rolling baseline, and turned into `use` / `pause` / `swap` calls for products she already owns. A personal flare curve unlocks after two finished cycles with 10+ scored accepted scans each, then warns before her usual flare window (two days early). Copy is cosmetic observation, not diagnosis. Face photos are processed on-device and discarded; the API accepts and stores numbers only.

## Current state

- **Backend:** `backend/` is a complete Dart HTTP API (`shelf` + `shelf_router` + `sqlite3`), runnable with `dart run bin/server.dart`.
- **Engine:** `packages/ritu_engine/` is a pure Dart library imported by the backend via path dependency.
- **Flutter app:** `app/` is wired to the API with `HttpRituBackend`/`RituBackend`, session persistence, `RituController`/`RituScope`, data-gated screens, auth/onboarding/settings/profile/periods/logs/products, live camera capture, gallery picker, and on-device numeric scan analysis (`image` package) uploaded to `POST /v1/scans`. Head pose uses eye positions; colour cast uses low-chroma bright eye pixels. iOS/Android camera and photo permissions are configured; Android allows local cleartext HTTP for `10.0.2.2`, `localhost`, `127.0.0.1` and defaults to `http://10.0.2.2:8080` on Android. The UI follows the system light/dark setting through `RituPalette` (`context.ritu`). Daily reminders use local device notifications (`flutter_local_notifications`) at 09:00 device time, with no push service; Android asks for notification permission when reminders are turned on.
- **Tests:** 67 backend integration/unit tests, 25 engine tests, and 11 Flutter app tests passing; `dart analyze`/`flutter analyze` clean; web build succeeds; process-level HTTP smoke test passed (health, register, numeric scan, Today).
- **Schema:** SQLite schema v2 (`users`, `period_starts`, `products`, `scans`, `daily_logs`, `saved_calls`) with tested v1-to-v2 migration; foreign keys and transactional writes. Password hashes are PBKDF2-HMAC-SHA256; tokens are HS256 JWTs with `token_version` invalidation.
- **API:** public `/health`, `/v1/auth/register`, `/v1/auth/login`; Bearer-protected `/v1/auth/logout`, `/v1/auth/me`, `/v1/profile` (+ `/password`, `/export`), `/v1/cycle`, `/v1/calendar`, `/v1/periods`, `/v1/products`, `/v1/scans`, `/v1/logs`, `/v1/today`, `/v1/curve`, `/v1/calls`, `/v1/phrase` (and `/phrase` alias).
- **Domain:** cycle placement with hormonal scan-only mode, late detection, calendar predictions; quality gate (`face_not_centered`, `head_pose`, `lighting`, `sharpness`, `makeup_worn`, `color_cast`, `color_band`), first-accepted color anchor, 14-acceptance baseline with z-scores after 7 accepted scans, deterministic rules, Today persisted calls, personal curve/warnings, 14-day safety escalation, canned sanitized wording.
- **Hardening:** body limit 64 KiB enforced while streaming and for declared length; malformed JSON/UTF-8 rejected; CORS + `no-store`; JSON errors; user isolation on all resources; cascade delete; profile export.
- **Docs/config:** `README.md` documents backend and Flutter app setup, config, endpoints, payloads, and rules; `.gitignore` covers runtime artifacts; `PRODUCT.md` and `CONTEXT.md` reflect the API plus `app/` client.
- **Repo state:** frontend app is committed on branch `application` and pushed to `origin`; backend/docs changes remain uncommitted on `main`.
- **Optional prototypes:** `pilot/analyze_pilot.py` (Python analysis demo) and `functions/` (experimental Node/Gemini wording stub) remain separate from backend runtime.

## Key files

- `backend/lib/src/app.dart`: `BackendApp` wiring, Shelf router, CORS/error middleware, streaming JSON body parser, handlers.
- `backend/bin/server.dart`: env-configured server, `0.0.0.0` bind, graceful shutdown.
- `backend/lib/src/config.dart`: `AppConfig.fromEnv` defaults/fallbacks and ranges.
- `backend/lib/src/security.dart`: PBKDF2, JWT, constant-time compare, opaque IDs/tokens.
- `backend/lib/src/auth_service.dart`: registration/seeding, login, profile, password rotation, export, delete.
- `backend/lib/src/database.dart`, `store.dart`, `models.dart`: schema v2, migration, SQL queries, JSON models.
- `backend/lib/src/scan_service.dart`: scan validation, quality/anchor gate, baseline z-scores, cycle placement.
- `backend/lib/src/cycle_service.dart`: cycle snapshots, periods, calendar, predicted starts.
- `backend/lib/src/product_service.dart`, `log_service.dart`: product CRUD and daily logs.
- `backend/lib/src/today_service.dart`: rules evaluation, saved calls, curve/warning/safety payload.
- `backend/lib/src/phrase_service.dart`: deterministic line selection and sanitization.
- `backend/lib/src/validation.dart`, `errors.dart`: shared parsing and `ApiException`.
- `backend/test/`: 11 test files covering security/config, auth, cycles, products/logs, scans, Today, curve/safety, isolation, migration, and phrase service.
- `packages/ritu_engine/lib/src/cycle.dart`, `metrics.dart`, `rules.dart`, `curve.dart`: cycle math, baseline/z-scores, product rules, flare curve/warning; label interpolation regression covered.
- `app/lib/data/models.dart`, `api.dart`: typed API models and HTTP/session backend abstractions.
- `app/lib/state/ritu_controller.dart`, `ritu_scope.dart`: app state, session restore, guarded API actions, 401 handling.
- `app/lib/notifications/reminder_service.dart`: local daily reminder scheduling and permission request.
- `app/lib/scan/scan_analyzer.dart`: on-device image analysis returning numeric `ScanMetricsPayload`.
- `app/lib/screens/onboarding_screens.dart`, `scan_screens.dart`, `dashboard_screens.dart`, `support_screens.dart`: auth/onboarding, scan flow, Today/Curve/Shelf, period/log/settings/profile screens.
- `app/test/fake_backend.dart`, `widget_test.dart`, `scan_analyzer_test.dart`: app fixtures, navigation/API-backed widget tests, analyzer tests.
- `app/ios/Runner/Info.plist`: camera/photo permission descriptions.
- `README.md`, `CONTEXT.md`, `PRODUCT.md`, `.gitignore`: current documentation and repo hygiene.

## Local toolchain

Dart 3.14.0 and Flutter on macOS. Run checks from each package:

```bash
cd backend && dart analyze && dart test
cd ../packages/ritu_engine && dart analyze && dart test
cd ../app && flutter analyze && flutter test
```

## Next phase

1. Add production hardening as needed: rate limiting, TLS/reverse-proxy deployment config, secret management, structured logs/request IDs, graceful migration failure behavior, and email-verification only if required.
2. Add OpenAPI/schema contract documentation or generated client models if needed.
3. Consider decrypt/rate-limit and timing-oracle review before public deployment.
4. Test on physical iOS/Android devices (camera/gallery permissions, image picker, backend reachability) and add device-level integration tests.

## Rules

- Safety first, then phase, then shine.
- High redness in 2+ zones pauses actives.
- One new active at a time; barrier care stays steady when redness is high.
- No medical claims, no diagnosis, no fabricated outcomes.
- Face photos never enter API payloads/storage; only numbers.
- Wording is deterministic, sanitized, bounded, and non-diagnostic.
- All user resource access must remain user-scoped.
