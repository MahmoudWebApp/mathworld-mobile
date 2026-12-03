# MathSuper — Adaptive Student UX (2026-12-03)
Owner requested one age-appropriate, enjoyable UX across Web and Flutter following real-device recordings and daily challenge screenshot. This plan supersedes visual-only acceptance for student surfaces. Work on review branches; do not modify Backend, Aiven, bank, API contracts, production, or release without separate approval.

## Design contract
One geometric identity and component system, Arabic/English and RTL/LTR, light/dark. Adapt presentation to existing selected educational stage/grade, not inferred age, not new personal data. Initial bands are proposals: early primary (roughly 7–9), later primary (10–12), secondary (13–18), university. Validate against published catalog, including non-grade tracks; default to accessible concise UI for missing metadata. No different entitlement, grading, reward or content rules. No extra dialogs/routes or compulsory age setting. A child should know what to tap from one glance; university learners should have concise professional access to deeper information when useful. One clear primary action per state; optional detail on demand. Minimum touch target 48 logical px where feasible, WCAG AA contrast, text scaling, screen-reader labels, logical direction, reduced motion. Meaningful actual progress and encouragement, no fake scores, pressure, punitive streaks, misleading animation or extra network requests.

## Work packages and acceptance
| ID | Work | Acceptance |
|---|---|---|
| UX01 | Audit real recordings and all student routes on both platforms | inventory actual task steps, text, heading states, duplication, load timings; baseline before changes; no blanket pass claims |
| UX02 | Age-adaptive presentation and shared standards | map real catalog levels to presentation; concise default, progressive detail, no extra selection or API |
| UX03 | Single stage/grade selection entry | choose stage then valid grade/level, reuse existing onboarding/selection flow; same-stage grade change possible; existing progress and validation preserved; cancel/back and failed requests safe; remove duplicate setting only after verifying its replacement |
| UX04 | Performance and continuity | measure cold/warm actual timings; audit request waterfall, repeat fetches, caching/scoping; no weakened auth or correctness; use skeleton and canonical title; separate backend findings for approval |
| UX05 | Daily challenge | red geometry and actual station states; one short progress message and obvious start/resume CTA; no visible UTC jargon or repeated bar; show next-question title only if useful; preserve date boundary, actual next unanswered, Premium gates, answer/result rules, empty/error/complete and review paths |
| UX06 | Learning journey and training | one clear continue action; fewer repeated cards/labels; simple age-appropriate progress; no invented route or intermediate guide; preserve filters, real data, access |
| UX07 | Problem solving and celebrations | legible math, clear choices and next/retry, accessible optional motion/sound; no new reward logic |
| UX08 | Remaining consistency | headers including problem detail and selection, loaders, square CTA, contrast, runtime version label and navigation; verify actual release version before changing label |
| UX09 | Parity and testing | AR/EN, light/dark, 320/390/768/desktop, text scaling, keyboard/touch, reduced motion; fixture tests plus real-device recordings; compare child/older learner tasks, count steps and load latency |
| UX10 | Release and educational acceptance | owner review and separate merge/publish/signing approval; teacher/student usability test with consent before formal launch |

## Proposed UX score (not measured yet)
Age-appropriate ease 25, performance 20, navigation 15, readability/accessibility 15, educational engagement 10, visual coherence 10, device parity 5. Evidence before scores; no assumed 100%. User task success and safety override aesthetics.

## Execution order
Start UX05 with a concise universal baseline on both clients; preserve station semantics and actual state. Then inspect UX03 full selection transaction before removing redundant entry; UX04 measurements and UX08 concrete defects next, then UX02/06/07 and acceptance. Record each diff, regression and blocker; avoid repeating completed SX work. Existing release: Web 6ca94f4, Flutter 1451c2a / signed 1.4.1 build 983. Do not overwrite release or claim real-device acceptance.
