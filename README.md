# Retail CRM

Multi-store retail CRM and e-commerce system for Windows, with offline POS and Indian GST.

## Architecture
Tauri 2 + React desktop (SQLite for offline POS) -> ASP.NET Core API -> PostgreSQL.
The API owns authorization. Offline sales are sent with an idempotency key and applied by `apply_sale`.

## Status
Done: core PostgreSQL schema (partial), idempotent sale function, GST line calculation, navigation definition.

Not built yet: API, authentication and permissions, desktop UI, SQLite/offline queue, website, payments,
invoices, refunds, reports, installer. This is not a usable application yet.

## Test
    node --experimental-strip-types --test shared/gst.test.ts
    psql -v ON_ERROR_STOP=1 -d testdb -f database/migrations/001_core.sql -f database/tests/apply_sale.sql
