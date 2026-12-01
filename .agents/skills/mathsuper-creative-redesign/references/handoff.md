# Design handoff — 2026-12-01

Status: D07 native redesign started; code implemented for home panels and fixed navigation; verification pending. Owner delegated design decisions end-to-end on 2026-12-01; no intermediate approval. Final release remains separate.
Prior visual prototypes: web PR #165 and mobile PR #131 retained the traditional structure. Do not count as completion.
Protected baseline: Backend #252 and Flutter #134 performance/report fixes, production Backend deployed, signed mobile APK built. No DB or bank access.
Next: inventory actual routes/components in both repositories and capture baseline evidence before proposing D01. Do not repeat decorative redesign.
Canonical plan: https://docs.google.com/document/d/11lgxBkxPoPqEJPGNb1L8Veb0mMn1co1zhhaaYae9YXg/edit

## Per-batch log template
- Date / phase / task:
- Status: not started | in progress | code implemented | tested | visually approved | released
- Scope and owner decisions:
- Before/after evidence and real measurements:
- Files / commit / PR:
- Tests actually executed and results:
- Blockers and unavailable verification:
- Next exact task:
- Release authorization: not granted for redesign

## Cross-platform alignment — 2026-12-01
- Flutter PR #135 previous HEAD 1e121c2: analyze and geometry run 46614585074 passed, documentation only.
- Synchronized skill and roadmap with Web PR #166, including delegated visual decisions and preserved product behavior. Web batch 3 corrected narrow challenge/exam action overlap from real CI screenshots; new regression CI pending. No Flutter UI code changed in this synchronization.
- Next native task: inspect Flutter routes and actual widgets; start native student landing/navigation using shared architectural principles, not web layout duplication. Require genuine Android screenshots and signed release only after approval.

## Batch 18 — 2026-12-01 / D07 first native implementation
- Added AtlasHomePanel (4e9adf7089c99c8648cc54491e7a739f798f3274) with directional native CustomPainter construction arcs, clipped painting, repaint isolation, theme surface and indexed composition. Applied to home progress and continue-learning panels, allowing metric values to wrap (313becb6ec1621a63d6459b577fbf196de0bc17c). Fixed bottom navigation surface without shadow (ce7a0b640c556cc194d4f2666511a6e8495022cc). Preserved all existing providers, lazy tabs, session gates, heartbeat, notification behavior, and routes. Added panel widget test for 320px, both directions/themes and 1.3x text scaling (93ae60bc332362ac09aae5e74f6316f5b9cdaf53).
- No Android screenshot, performance measurements, completed new CI or signed release yet. Next: verify analyze/widget tests and workflow coverage, extend native learning journey/category and problem details. No database or bank access, no merge or deploy.

## Batch 19 — 2026-12-01 / D07 topics and problem studio
- Batch 18 analyze/geometry 46636026740 and stage analyze 46636026802 succeeded. Geometry workflow log confirmed new panel test was not included in its explicit test list; added it to existing flutter-geometry-ci.yml (c6ee7d5a9637246629296f2e0c8ed1ed16b619cf). Android builds still running at last check.
- Added optional construction rendering to AtlasHomePanel (52db28ecf4b01606110d648aca7c2185fd81fa31). Integrated the panel and flat stage-accent cards in published track workspace; adjusted narrow and large-text column breakpoints (437983538e5d126076c7376c40fa0c8a966fe239). Applied heading treatment to legacy category screen (0fb15a2a9d5b88e8e481cd1a5686f77bdba509b4). Problem question now uses clear, geometry-free atlas panel and numbered options with directional state rail, retaining native RadioGroup, math rendering, answer callbacks, gating and result behavior (238a023389eccf1fdebcb976f0a3993932efbbfd).
- New CI and Android visual validation pending. Next verify actual tests and screenshot artifacts, then native favorites/solved/notebook, badges, reports, settings/auth. No database or bank access, no merge/deployment or signed release initiated by this batch.

## Batch 20 — 2026-12-01 / D07 practice collections and compiler repair
- Batch 19 Flutter analyze failed at problem_details_screen.dart:872 with undefined TextDirection.ltr due to localization import conflict. Fixed using existing ui.TextDirection.ltr alias in 5840a641b4f856f6f42ff5ed35ca8f067309409e. Fix workflow status at observation: MathWorld Android (one app, Google sign-in) 46637812060 in_progress/pending; Flutter analyze and geometry tests 46637812319 in_progress/pending; Mobile social auth Android build 46637812087 in_progress/pending; Flutter learning stage analyze 46637812056 completed/success. Web PR #166 HEAD 781fab1f32071aad26ace5b2817afe04100f77c5 passed all three workflows.
- Added shared native PracticeCollectionHeader and applied it to populated and empty favorites/solved views; notebook due filter and rows now use flat atlas panels with mastery accent and no decorative geometry behind math. Preserved providers, pagination, routes, scoped reset confirmation and due-only filter. Commits 10887a1c988a52debde4621b10901dea20f7b6ea, 5cf1fdc979e2be340fec23f4bf869570a06aff7d, b5eff52235bfea30d9e5535d48597e09fa6041c5, 3bd2a0841a0b507bf953fa154309768e5607405c, f7ef84da80b8621d125dbd0e72c672577e0bbce7.
- Expanded existing CI-included widget test with collection heading count and 320px 1.3x RTL/LTR light/dark cases (5d0ab674b367ce15740da0725f588a6df6765790). New CI pending; no device screenshot acceptance. Next verify actual tests and fix any failures before continuing badges/reports/certificates. No production merge/deployment, Aiven connection or bank changes.

## Batch 21 — 2026-12-01 / D07 achievements, grade reports, certificates
- Batch 20 Flutter learning stage analyze 46638010171 and analyze/geometry 46638010491 succeeded. CI log explicitly confirms all four 320px panel/collection-header cases passed (RTL/LTR, light/dark, 1.3x text). Android builds still in progress at last observation.
- Reworked native badge tiles and earned badge summary with distinct locked, earned and pending accents; retained existing eligibility, counts, grouping and paging (866d1a5c4adeef09d04089be61bfaf4bd572ac97). Grade report now uses architectural summary, flat metric cells and category detail panels; calculations, scoped data and export handlers unchanged (568c0f393577286ef48354c0e990407fcef41c2a). Certificates use restrained gold academic ledger and eligibility/issued record panels; original PDF preview, verification, issuance policy and handlers unchanged (1253ca9f1ef2a7a60c20ade2b5596811c4192f09).
- Added populated grade report widget test for 320px, both directions, 1.3x text with synthetic 30% completion and 80% accuracy; existing CI test file (76339dfd5cf7f32fa7e928e3fb8ae791ab7922c6). New tests and visual verification pending. Next verify CI, then leaderboard, daily challenge/custom exams, settings/auth, motion and visual acceptance. No production merge/deploy, database or bank changes.

## Batch 22 — 2026-12-01 / D07 native competition and assessment
- Batch 21 stage analyze 46638521741 succeeded; geometry workflow 46638521422 failed in two new 320px grade report tests because ListTile inside a decorated panel had no local Material ink surface. Fixed shared MobilePanel and AtlasHomePanel with transparent Material (7fd8145776c174317b46f5038a8c6d4cf9e6bf85, 92a4a2a6457198389d5eadfbfc06eb84ad92758b). Kept assertions and added tappable ListTile test (6767012d9780e75095f6abbc43a7438afa6058ad). Fix workflow observation: Mobile social auth Android build 46639015739 in_progress/pending; MathWorld Android (one app, Google sign-in) 46639015729 in_progress/pending; Flutter learning stage analyze 46639015732 completed/success; Flutter analyze and geometry tests 46639015724 in_progress/pending.
- Native podium uses atlas surface and rank-dependent gold/silver/bronze rails; current-user tint retained. Daily challenge has red accent and flexible progress cells; learning sessions have atlas progress and clean math panel; custom exam setup, progress and question surface share native system. Commits ada7ff377a8b9c1909d0d1f3421a75d22363d734, ba7908306640482e204a339aa24a9b3105b043a1, e19c4d9014be819a2585b95465bf8ed9571ba1a1, 58c3857a1beac9583a76336ffe8060e8f8061749. Preserved original leaderboard values, assessment flow, permission checks, session requests, and certificate actions.
- New full CI and device visual validation pending. Next verify report and interaction tests, finish native settings, auth and onboarding; then motion refinement and visual/performance acceptance. No production merge/deployment, Aiven connection or bank changes.
