# Product


## Platform

adaptive

## Stack

Dart backend API (`backend/`) with Shelf, SQLite, PBKDF2/JWT auth, and the pure Dart `packages/ritu_engine/` rules library. The repo is backend-first; the earlier Flutter app, browser demo, and static design board were removed, and a client UI is reintroduced separately against this API.

## Users

Primary user: a woman aged 18–35 who gets breakouts that follow her cycle, owns 4–6 skincare products, and cannot tell whether a flare came from her cycle, a new product, food, or stress. She often changes products mid-flare, which makes the useful signal unreadable.

Situation: daily skincare routine at home, usually morning or evening, with a phone nearby. She wants a one-minute daily action, not a lecture or a diagnosis.

Job: “Tell me what to do today with the products I already own, and tell me whether this breakout is my cycle or my product.”

## Product Purpose

SamaTvak places daily skin scans on the user’s own cycle day, learns her personal skin curve after two cycles, and warns her 2–3 days before her usual flare. It turns per-scan redness and shine numbers into a daily Use / Pause / Swap call for products she already owns.

Success in the MVP: the API supports the daily loop end to end (scan quality gate, numeric metrics, cycle placement, Today plan, and logs) and returns a personal curve plus early warning after two cycles with enough scored accepted scans.

## Positioning

The differentiator is the user’s own curve, not textbook phase rules: scores are relative to her own baseline, the curve is aligned to her cycle, and product changes sit on the same timeline so one change at a time stays readable. Face photos are processed on-device and discarded; only numbers are stored.

## Operating Context

- Onboarding captures last period date, usual cycle length, usual breakout week, hormonal-contraception status, and 4–6 owned products.
- Daily loop: guided scan → quality gate → on-device redness/shine for T-zone and cheeks → z-scores vs own 14-day rolling median → cycle day and phase → Today card → one-line log.
- Personal curve unlocks after two finished cycles with at least 10 scored accepted scans each; warning fires 2 days before the usual flare offset derived from the user’s own cycle data.
- Scan-only mode applies when the user is on hormonal contraception.
- Demo/testing histories are supplied through registration seeds (period starts, products) and numeric scan payloads; the API does not fabricate on-device results.

## Capabilities and Constraints

- Deterministic rules engine: safety rules first, then phase, then shine. It outputs Use / Pause / Swap. A language model may phrase the explanation only.
- Scan metrics: CIELAB a* mean for redness; share of bright, nearly colourless T-zone pixels for shine; robust z-scores against the user’s own baseline.
- Quality gate: head pose within 10 degrees, exposure/colour cast close to the first accepted anchor scan, and a yes/no makeup tick. Makeup detection is out of scope.
- Face photos are never accepted or stored by the API. Only numeric scan metrics, cycle placement, product names, and log data are persisted; wording is generated from bounded numeric/text payloads.
- Backend storage is user-scoped SQLite; export and delete-all are implemented. Encryption at rest, backup, and production deployment hardening remain later work.
- Copy must read as cosmetic observation, not diagnosis. A 14-day high-redness streak sets a `seeDoctor` escalation flag; wording never diagnoses or prescribes.
- Visual token values for any future client will be derived from the user’s supplied visual description during design work.

## Brand Commitments

- Name: SamaTvak (user-confirmed for UI copy).
- Working concept: skin has seasons inside one month; earlier working name Ritu is not the product name.
- Voice: calm, observational, playful and editorial; never scolding, medicalised, or alarmist.
- Binding visual reference from the user: playful editorial pastel bento/card UI with crisp dark ink (#111–#1E1E1E), thin dark outlines, soft pastel card fills, high-contrast display headings and tabular metrics, screen-to-screen pastel shifts, and a compact floating pill bottom navigation.

## Evidence on Hand

- Supplied MVP study dated 9 Dec 2026, including market map, rules, tech stack, data model, risks, validation plan, and four-week build plan.
- User-supplied visual reference image path: `/Users/saksheee/Downloads/Build the Excitement Before the Event with Free Event UI Kits.jpg`; image itself cannot be viewed in this session, so the user supplied a detailed written description.
- Backend implementation and automated tests exist; no end-user app testing, pilot results, or clinical review has been supplied. Do not fabricate testimonials, outcomes, or medical claims.

## Product Principles

- Personal baseline beats population thresholds.
- The face stays on the phone; the product earns trust with data minimisation.
- The daily call must be legible in one minute.
- Phase rules are a prior; the user’s own curve may override them.
- One change at a time protects the signal.

## Accessibility & Inclusion

- Test on Fitzpatrick IV–VI volunteers before launch; relative scoring avoids fixed redness thresholds that can misread darker skin.
- Support Dynamic Type / font scale and Reduce Motion / remove animations on the respective platforms.
- Dark appearance and high-contrast legibility must be designed, not inverted as an afterthought.
