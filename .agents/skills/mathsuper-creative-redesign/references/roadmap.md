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
