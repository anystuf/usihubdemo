# USI Hub — v0.5 Supabase connected workspace (development sandbox)
Project `usi-startup-tracking`, ref `ineadvwryvxhkthddelv`, Singapore, ATH Research. Dashboard: https://supabase.com/dashboard/project/ineadvwryvxhkthddelv

## Run and access
Serve the independent `public/growth-workspace-v05/` folder over HTTPS. This workspace uses the existing public Supabase project URL and publishable key; it does not use or expose any service-role key. Password sign-in requires a provisioned Supabase Auth user. There is no client signup, simulated role switch, or browser-local data store. Tokens are held in memory only; reload or expiration requires sign-in. Supabase logout clears the local session immediately; access tokens may otherwise remain valid until expiry. The database administrator must invite/create a user in Authentication > Users, confirm email/password setup, and then grant participation-level access using SQL Editor. Never use a privileged key in the frontend. Example (replace placeholders with verified UUID/code; do not grant all records by default):

```sql
insert into public.access_grants(user_id,participation_id,role)
select '<verified-auth-user-uuid>'::uuid,p.id,'sga'
from public.participations p where p.code='DEMO-IP-01'
on conflict (user_id,participation_id) do update set role=excluded.role;
```
Use `manager` for scoped read-only review. Remove a grant to revoke access immediately; no grant means no visible records. Project dashboard access requires separate organization permission. No actual team accounts or grants were created. Auth project settings (including public signup) need admin review before real onboarding; no data is visible to newly registered accounts without grants.

## Database changes
Core migration `20261214091632_v13_startup_tracking_core`; v0.5 migration `20261214092251_v13_atomic_growth_update_v05`. The live database already has these migrations. Do not rerun them on this project. `save_growth_update` is SECURITY INVOKER, granted only to authenticated users; validates scope, payload and metric links, uses request UUID plus exact JSON payload for idempotency, records one Activity and its linked metric revisions/notes/tasks/strategy/document links atomically. A synthetic committed QA fixture was read in a separate database call; its temporary test user was removed. All existing Firestore and v0.4.2 code/data remain unchanged.

## Scope and release limitations
SGA can create growth updates/objectives/indicator assignments, update objective and follow-up state/outcome, and read authorized profiles, indicators, session history and docs. Manager is scoped read-only; activity narrative, notes, founders, follow-ups, lifecycle reason and documents are restricted. Master profiles, cohort/participation changes, grant administration and imports remain admin-managed. No destructive delete, real data migration, AI calls, Excel import, or full v0.4.2 feature parity. Query cap 500; add pagination for production. This is an independent sandbox, not the approved official schema. Trường and Phát must review schema and permissions. On uncertain Growth Update result, retry same form in same browser session; after a reload or login, check history before resubmitting since retry token is in memory only.

## Validation
Live PostgreSQL: tested permitted SGA RPC with all linked data, idempotent repeat, rejection of changed payload with same request ID, invalid metric and cross-participation rollback, manager/unassigned/anon denial, and actual committed persistence across independent SQL calls. Temporary identities rolled back or removed. Advisor: two informational `RLS Enabled No Policy` items (audit_logs, import_batches intentionally admin-only). Browser: 16 passed Chromium checks using mocked Auth/REST and storage shim; real browser login, HTTPS/CORS, actual access token and Data API behavior were not exercised because network access was blocked in the execution environment. No production sign-off. Before onboarding real data, verify actual Auth sign-in, scoped REST reads, denied reads/writes, submit and re-login persistence using administrator-approved test accounts; then verify production policies and privacy.
