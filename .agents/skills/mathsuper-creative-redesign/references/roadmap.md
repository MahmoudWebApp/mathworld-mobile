# Roadmap — Mathematical Architecture v1.0

Canonical plan (Arabic): https://docs.google.com/document/d/11lgxBkxPoPqEJPGNb1L8Veb0mMn1co1zhhaaYae9YXg/edit

References: https://lusion.co/ | https://activetheory.net/ | https://bruno-simon.com/ | https://www.awwwards.com/shader/ | https://www.awwwards.com/sites/bauhaus-2-0 | https://www.awwwards.com/sites/studio-bauhaus | https://themeforest.net/ | https://tabnav.com/blog/best-website-design-examples | https://ciechanow.ski/ | https://linear.app/
Study architecture/creative portfolio templates (Bauhaus, Cassio, Monolit, Asli, Norio, Linefolio); verify exact demos and licenses. Extract principles, not copied templates or assets. Do not claim to have tested motion without doing so.

| ID | Deliverable | Acceptance gate |
|---|---|---|
| D00 | Inventory web public/student/admin/supervisor and Flutter routes, components, baseline screenshots, states, performance | Evidence matrix, actual screenshots; record unavailable cases |
| D01 | Study references; 3 genuinely distinct directions for public and student home, desktop/mobile | Select and document a genuinely distinct direction under delegated design authority; final owner review at completion |
| D02 | Complete tokens and component system, icons, layouts, interaction and loading states | Component specimens, RTL/LTR/light/dark, internal visual QA |
| D03 | Working prototypes of full public and student journeys | Real interaction, label sample data; local/branch review before production release |
| D04 | Web public, stages, marketing, policies, contact, pricing, authentication | Reviewed compositions and preserved routes/SEO/auth |
| D05 | Web student: home, grade/category, problems/solve, reports, favorites/solved/notebook, practice/challenge, exams, achievements, certificates, leaderboard, settings, subscription, notifications | All features and real states retained |
| D06 | Web admin and supervisor: navigation, lists, forms, filters, reviews, reports | Role permissions and workflow unchanged; dense practical UI |
| D07 | Flutter native student/auth UI across every route | Same visual language, native interaction, small/large phone |
| D08 | End-to-end visual, functional, accessibility and performance QA | Actual comparative evidence, CI and device tests |
| D09 | Owner-approved release | Coordinated main merge, one production web URL, signed APK, no bank publish |

QA matrix: 1440/1280 desktop, 768 tablet, 390/360/320 web mobile, Android small/large, 1.3x text scaling, AR/EN x light/dark, loading/empty/error/locked, keyboard/focus, touch and reduced motion. Target WCAG AA. Proposed web targets LCP <=2.5s, INP <=200ms, CLS <=0.1 in stated test conditions; do not report targets as measured outcomes. Compare before/after under same conditions. No unnecessary continuous animation or GPU load on problem/report screens. Do not regress prior report and notebook fixes.

## V2.0 — Mobile-first visual parity and device acceptance (2026-12-01)
The owner reviewed the actual Android 1.3.0 signed release in Arabic/light and considers web substantially more distinctive. This is a reopened mobile design gate, not an approved visual release. Keep the current web Mathematical Architecture direction as the reference, but design native mobile compositions rather than shrink desktop or repeat numbered panels with colored top rules. The prior roadmap remains valid for web; this section supersedes the superficial mobile refinement approach.

| ID | Deliverable | Acceptance |
|---|---|---|
| M01 | Native shared design system: typography, geometry, density, cards, icons, surfaces, inputs, states, navigation, loaders | One shared implementation per recurring component; consistent brand gradient, stage colors, semantic reward/status colors, dark/light contrast; readable Arabic and English; purposeful motion |
| M02 | Student home and achievement preview | Distinct architectural composition and meaningful progress visualization, compact useful hierarchy, aligned badge previews; preserve live stats, resume learning, certificates and activity |
| M03 | Stage/grade selection and category atlas | Remove oversized blank card space and duplicate headings/copy; stage geometry, clear selected state, accessible adaptive grid, existing navigation and entitlement unchanged |
| M04 | Solution studio and result dialog (P0) | Opaque readable options, visible selection/feedback, safe system insets; result header, scrollable content and footer must not overlap; PDF/Word and next/back reachable; loading/retry states; correct math rendering and existing gates |
| M05 | Problem lists, favorites, solved, error notebook | Shared cards and status/point/action hierarchy; explicit favorite removal with error/pending states; consistent review actions, five-item pagination; no accidental mutation |
| M06 | Achievements, leaderboard, daily challenge | Distinguishable earned/unearned, real ranking and privacy preference, red challenge progression, consistent segmented controls |
| M07 | Exams, certificates, analytics | Compact form, consistent tabs and action rows, meaningful chart/metric hierarchy; retain history, confirmation and downloads; shared math rendering in recent attempts; no raw delimiters such as $$ |
| M08 | Free/Premium parity | Match verified web benefit definitions and eligibility, conditional exam availability, correct actual export formats, current plan and activation behavior; do not invent features or prices |
| M09 | Settings, bottom navigation, auth and onboarding | Native distinctive navigation without changing destinations; consistent icon sizes and sections; no clipped system-bar content; preserve Google, recovery, verification and release policy |
| M10 | Native mathematical motion | CustomPainter/geometry, bounded entrance and state transitions, reduce-motion fallback, no permanent background animation in study/report flows; measure actual frame performance |
| M11 | Device acceptance | Actual before/after Android captures of every changed journey, AR/EN, light/dark, 320/360/390 logical px, tablet, 1.3x text, system gesture and 3-button nav, keyboard, scroll, modal/download/next; Flutter analyze/tests and signed build. No claims based only on code or fixture |
| M12 | Release | Owner approval, coordinated merge to main, existing signed APK pipeline and single web production URL. No mandatory update, bank release or Aiven access |

Evidence and priorities: user screenshots show bottom content visually crossing the Android navigation bar on solve and notebook/upgrade, cropped PDF/Word in the result dialog, weak answer labels, identical-looking badge tiles, uneven density, default-looking bottom navigation and over-visible plot background. Raw $$ appears in recent report attempts; inspect shared renderer before any content correction. Report on mobile shows 7/142, 70 points, 11 attempts, 72.7% accuracy; leaderboard 7 solved and 70 points. Earlier web screenshots 6/142 and 60 points on home but zero in report are not simultaneous evidence; compare same account/track/time and API contracts offline, without Aiven. Free/Premium text differs (CSV vs Excel, document/challenge benefits); verify contracts and preserve feature flags. No user email or other personal screenshot details copied into docs. Prioritize M04 safety/legibility and M01 foundation, then M02/M03, remaining M05–M10, M11/M12. All M packages are pending implementation as of this plan update. Web batches 33–39 are staged in PR #168, not released or visually approved; web acceptance continues alongside mobile without expanding scope.

### M04-A progress (2026-12-01)
Candidate implementation committed: bounded shared result dialog, accessible scroll/action layout, early document action placement, opaque answer surfaces and signed-in solve SafeArea. Eight synthetic dialog tests authored, CI and physical Android review pending. M04 remains open; next verify CI and actual solve/export flow, then M01 foundation and native home/navigation. No bank or production changes.

### M01/M02-A progress (2026-12-01)
Native navigation and authoritative home progress ledger committed in PR #137, plus five authored fixture tests. Previous M04-A analyze/geometry and stage analyze passed; secondary Android test build blocked by Gradle dependency resolution. New changes pending CI/device verification. Continue M03 and remaining M01/M02 tasks; no production release.

### M03-A progress (2026-12-01)
Shared intrinsic-height topic cards and stage selector candidate committed; four narrow bilingual/light-dark widget tests authored. Previous M01/M02-A analyze, geometry and main Android build verified successful. New CI, actual device acceptance and remaining grade selection UX pending. Continue M05 and M07, then visual acceptance.

### M05-A / M07-A progress (2026-12-01)
Favorite removal, compact study collection surfaces and report math title rendering committed; two new tests authored. M03 height test failed in four cases despite successful analysis; header layout corrected without relaxing assertions, verification pending. Continue M06 and remaining M07/M08 after checking CI. No production release.

### M06-A progress (2026-12-01)
Achievement state tiles, narrow-friendly leaderboard and red daily challenge progress committed; four authored widget tests. Prior M05 CI regression findings addressed through compact topic spacing and correcting the favorite test finder, unchanged assertions. Rerun pending; M03/M05/M06 still open for acceptance. Next M07/M08.

### M07-B progress (2026-12-01)
Report, exam and certificate candidate refinements committed with report math and metric tests. Previous M06-A geometry, stage, navigation and main Android CI verified successful. Latest CI and physical acceptance pending; same-scope cross-platform report value comparison remains open. Next M08/M09, then final review; no production release.

### M08-A progress (2026-12-01)
Aligned mobile plan catalogue with web; corrected Excel copy, added existing PDF/Word and challenge benefits, preserved conditional exams and current routes. Five authored tests pending CI. Previous M07-B all five CI workflows passed. Continue M09/M10 and remaining B01 before acceptance; no release.

### M09-A progress (2026-12-01)
Shared account panel, compact settings and activation screen refinements committed; four authored keyboard/large-text tests. M08 CI queued at start; latest CI and device acceptance pending. Continue M10 and B01, then comprehensive acceptance with remaining onboarding/auth interactions. No release.

### M10-A progress (2026-12-01)
Native finite press/indicator and settled wordmark implemented, four motion/state tests authored. No measured frame-performance or latest CI claim. Next complete B01 and comprehensive M11 acceptance; M12 remains approval-gated.

M11-C: candidate CI verified, signed app job skipped (release remains gated), separate Android test build passed. Offline report scope audit identifies differing endpoint contracts; physical-device and same-scope report evidence remains pending. See device-acceptance.md. No release.


M11-H: added isolated Flutter shared-report metric/large-text fixtures and scope request/cache regression; no production code changes. Web code-identical repeat smoke passed. New Flutter CI and real Android checks pending; Web canonical current-grade report integration remains a separately reviewed scope decision. No release.


## XP01–XP10 — single cross-platform closeout (2026-12-02)
Use [student-cross-platform-closeout-20261202.md](student-cross-platform-closeout-20261202.md) as the authoritative execution matrix for the recording and follow-up screenshots, with dated handoff evidence. Continue on Flutter PR #140; no repeated redesign. Web edits require owner notice and approval; this documentation does not authorize release or Web code changes. Next: latest CI, then XP02 compact collection cards.
