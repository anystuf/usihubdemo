# V1-3 — Tracking Startup Information | revised Task 1 design pack v1.1
Date: 2026-12-16 • Scope revision after PM feedback • Proposed, approval pending.
Baseline: M04 v1.0 (14 Dec), Feature Design Pack (13 Dec), E01–E10 BA evidence. Preserve these as historical records. SGA interviews identify needs, not an exclusive target persona. Product objective: authorized UII staff maintain, retrieve and track startup data, irrespective of incubation workflow. No SGA-only ownership assumption.
## 1. User stories and traceability
| New ID | As an authorized user, I want to… | Screen | AC | Baseline mapping |
|---|---|---|---|---|
| US-R01 | Search, filter by cohort/sector/stage and sort startup directory | S-R01 | AC-R01 | US01, DD01 |
| US-R02 | Create/update startup core profile, with stable ID | S-R02 | AC-R02 | US01, DD01 |
| US-R03 | Maintain people/contact, program/cohort participation, and document references | S-R02 | AC-R03 | US02/03/08 |
| US-R04 | View/edit structured and custom current attributes grouped by data category | S-R02/03 | AC-R04 | US04, DD03 |
| US-R05 | Define new typed fields and metrics without schema migration | S-R03 | AC-R05 | US05, DD03 |
| US-R06 | Record dated metric observations and see history/trend, source and unit | S-R02/04 | AC-R06/07 | US05, DD03/04 |
| US-R07 | See only authorized records/fields and perform authorized actions | All | AC-R08 | US09, V1-1 |
| US-R08 | Retrieve linked documents and evidence without bypassing external ACL | S-R02 | AC-R09 | US08 |
Evidence: DD01 (E03/05/09 fragmented context) → directory/profile; DD03 (E02/07/08 variable indicators) → configurable fields; DD04 (E03/05/09 history) → dated observations. DD02 (E01/02/10 repeat entry) → reusable direct data entry; unified Growth Session deferred. DD05 (E04/07/09 support) → deferred V1-4/workflow backlog. Evidence inherited from BA; no new interviews or measured performance.
## 2. Screen list and interaction
S-R01 Startup Directory: search, cohort/industry/stage filter, sort name or updated; open record/create.
S-R02 Startup Profile: identity, description, stage, sector, location, website; founders/contact references, program participation, documents; grouped current fields, dated metrics; edit authorized records.
S-R03 Field Catalog: create definition (key, label, data group, type, unit, mode current/time-series, applicable scope, requiredness). Do not silently change historical meaning; retire/version instead. Prototype implements additive fields with global definitions only; scope/requiredness/version governance pending.
S-R04 Metric history/editor: choose definition, observation date, typed value or missing/N/A, source; history table and numeric trend. Do not conflate zero/missing/N/A. No growth-session dependency.
Flow: Directory → Profile → Edit current data or add observation → Profile; Catalog → define field → visible in profile. No OKR/session/task/assistant navigation in revised prototype.
## 3. Fields and schema diff (logical; Trường to confirm)
Reuse Startup master (id/name/description/sector/stage/location/website/created_at/updated_at), Person/Founder relation (V1-5), Program/Cohort and Participation (many per startup), DocumentLink (title/url/category/source). No duplicate master per cohort.
Reuse/extend V1-2 FieldDefinition/IndicatorDefinition: id, stable key, label, group_id, data_type (text/number/date/boolean/select), mode (current/time_series), unit, options, scope, required, active, version. Proposed groups for review: identity/context, team, product, market/customer, finance/funding, traction/performance, documents/other. Exact previously agreed data taxonomy must be confirmed with PM; demo grouping is provisional.
Add/reuse FieldValue: startup_id, definition_id, typed_value/status, source, updated_at/by; unique startup+definition for current values.
Add/reuse MetricObservation: id, startup_id, definition_id, observed_on, typed_value/status, unit derived from immutable definition version, source, created_at/by; uniqueness startup+definition+date (explicit correction/version policy pending). No silent overwrite; append dated observations, preserve history. Store value status separately (known/missing/not_applicable); 0 is valid. Index cohort, stage, sector and observation lookup. Referential integrity, validation, audit and transaction rules server-side. Production physical diff and migration not approved.
## 4. Roles & visibility (proposed)
Authorized viewer: scoped read/search/list; authorized editor: scoped create/update profile and observations; data admin: scoped field catalog management; external/unauthorized: deny. SGA/manager are examples of role assignments, not mandatory role types. Apply record/field/action authorization server-side incl. API/export; sensitive contacts and documents restricted by grants. No destructive delete in V1; no production access claim from browser demo. Phát to approve mapping to V1-1.
## 5. Acceptance & test plan (not yet UAT)
AC-R01: combine cohort/sector/stage filter, clear, sort, search; results match permitted records.
AC-R02: create unique stable ID, edit A, reload, B unchanged; required name.
AC-R03: link existing Person/program/cohort/document IDs without duplicates; previous participation preserved (production integration pending).
AC-R04: enter typed current field; reopen/reload; invalid values rejected; unrelated values unchanged.
AC-R05: define new current and time-series field; immediately appears in appropriate section; duplicate key/label rejected; no schema migration.
AC-R06: add dated observations for a metric; chronological history, numeric trend, source/unit displayed; same-date duplicate rejected.
AC-R07: distinguish 0, missing and N/A; reject invalid type; do not chart missing/N/A as zero.
AC-R08: production API denies unauthorized access/updates incl. list/export; browser simulation cannot validate this.
AC-R09: valid HTTPS document references retained; no external ACL grant.
AC-R10: failed save does not mutate stored records; reload persistence, isolated demo storage; no data uploaded.
AC-R11: baseline Growth Workspace v0.4.2 and v0.5 remain unchanged.
## 6. Components and dependencies
Reuse directory/table/filter, profile header, dynamic form, date/typed inputs, history, chart, permission-aware actions. V1-1 access/audit; V1-2 catalog and field contracts; V1-5 person/org; V1-6 reporting read model. V1-4 support link is a future integration, not a required V1-3 workflow.
Defer Growth Session, structured meeting minutes automation, OKR roadmap, action/follow-up/tasks, assistant, support delivery, full dashboard and Excel import UI (retain old implementation; confirm import priority). Do not delete BA or existing database.
## Review gates
Nguyễn + Khôi: test revised workflows and reconcile exact category list. Thiện: approve revised scope and prioritization. Trường: map logical to physical schema and confirm migration. Phát: approve permissions, server enforcement. Design team: shared UI alignment. No production deploy or sign-off asserted.
Prototype: public/startup-tracking-v1/index.html; synthetic data, browser localStorage, no backend/real auth. Separate baseline routes retained. UAT pending.
