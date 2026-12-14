# M03 v0.3 — Integrated demo

Independent static demonstration, fictional data only. No Firestore or production changes. The four views use the same browser-local store (`usi-m03-v03-integrated-1`).

## Review route
Dashboard → Startup directory → Mộc Lab → Growth Update → Incubation Tasks → complete follow-up → Dashboard → Growth History. Metric cards open a right-side drawer. Switch IP06 / Sandbox02 to verify isolation.

## Validation
24 targeted regression scenarios passed in Chromium (16 frontend checks, 8 simulated/conditional); AC25 remains a human usability review. Core four-view integration passed, including check-in, follow-up lifecycle, cohort drill-down, master profile rename and activity evidence. Support-needs aggregation is demo-only; independent V1-4 integration and shared platform theme/language are not implemented. Browser storage was shimmed because origin navigation was blocked; real persistence and backend permissions remain unverified. Tested click path and page widths 1440, 1024, 390; no observed JS errors.

## Deployment
The existing GitHub Pages workflow deploys this directory without replacing the old demo pages. This documentation commit triggers a fresh workflow after the earlier run encountered an artifact metadata failure and its retry found duplicate artifacts.
